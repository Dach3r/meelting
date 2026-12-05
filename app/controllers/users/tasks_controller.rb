module Users
  class TasksController < ApplicationController
    include TaskOwnerScoped

    before_action :require_task_owner, only: %i[new create cancel drafts discard_draft update_agents]

    def index
      return redirect_to user_tasks_path(@owner.username, **filter_params.merge(repository: @repository.slug)) if @repository

      load_task_list
      raise ActiveRecord::RecordNotFound if !task_owner? && !@filtered_repository && visible_tasks.none?
    end

    def show
      @task = find_task(params[:id])
      return redirect_to user_task_path(@owner.username, @task, **filter_params.merge(repository: @repository.slug)) if @repository

      @agent_runs = @task.agent_runs.includes(pull_request: :repository).order(created_at: :desc).limit(10).to_a if task_owner?
      if task_owner?
        @agent_provider_configured = agent_provider_configured?
        @account_agents = @owner.account_agents.joins(:agent).includes(:agent).order("agents.name")
        @selected_account_agent_ids = @task.account_agent_ids
      end
      @selected_task = @task
      load_task_list
      render :index
    end

    def new
      return redirect_to new_user_task_path(@owner.username, repository: @repository.slug) if @repository

      repository = filtered_repository
      task = @owner.tasks.create!(status: :created, title: "", wizard_step: Task::WIZARD_STEPS.first,
        wizard_status: Task::INITIAL_STATUSES.first, repositories: [repository].compact)
      redirect_to user_task_wizard_path(@owner.username, task, task.wizard_step, repository: repository&.slug)
    end

    def drafts
      @drafts = @owner.tasks.created.includes(:user).order(updated_at: :desc)
    end

    def discard_draft
      task = @owner.tasks.created.find(params[:id])
      repository = filtered_repository
      task.with_lock do
        raise ActiveRecord::RecordNotFound unless task.created?

        task.destroy!
      end
      location = params[:return_to] == "drafts" ? drafts_user_tasks_path(@owner.username) : user_tasks_path(@owner.username, repository: repository&.slug)
      redirect_to location, status: :see_other
    end

    def create
      @task = @owner.tasks.new(task_params.except(:repository_ids))
      if assign_task_repositories && assign_task_assignee && persist_task_and_labels
        redirect_to user_task_path(@owner.username, @task), notice: t("tasks.created"), status: :see_other
      else
        load_form_options
        render :new, status: :unprocessable_entity
      end
    end

    def update_agents
      task = find_task(params[:id])
      ids = params.expect(task: [account_agent_ids: []]).fetch(:account_agent_ids, []).compact_blank.uniq
      saved = @owner.with_lock do
        task.with_lock do
          activations = @owner.account_agents.where(id: ids).to_a
          next false if task.canceled? || activations.size != ids.size

          task.account_agents = activations
          true
        end
      end
      message = saved ? { notice: t("agent_runs.profiles_saved") } : { alert: t("agent_runs.errors.invalid_profiles") }
      redirect_to user_task_path(@owner.username, task, anchor: "agent-runs"), status: :see_other, **message
    end

    def cancel
      task = find_task(params[:id])
      task.canceled! unless task.canceled?
      redirect_to user_task_path(@owner.username, task), notice: t("tasks.canceled"), status: :see_other
    end

    private

    def load_task_list
      @filtered_repository = filtered_repository
      @task_filters = filter_params
      base_tasks = visible_tasks
      base_tasks = base_tasks.where(id: @filtered_repository.task_repositories.select(:task_id)) if @filtered_repository
      matching_tasks = base_tasks.merge(Task.filter(**@task_filters.except(:status, :repository)))
      @task_status_counts = matching_tasks.group(:status).count
      @tasks = matching_tasks.includes(:assignee, :labels, :repositories).ordered
      @tasks = @tasks.where(status: @task_filters[:status]) if @task_filters[:status]
      @has_tasks = @selected_task.present? || @tasks.load.any? || (@task_filters.any? && base_tasks.exists?)
      @can_manage_tasks = task_owner?
    end

    def filtered_repository
      slug = filter_params[:repository]
      @owner.repositories_visible_to(Current.user).find_by!(slug: slug) if slug.present?
    end

    def task_params
      fields = params.expect(task: [:title, :description, :status, :priority, repository_ids: []])
      raise ActionController::BadRequest if fields[:status] == "created"

      fields
    end

    def filter_params
      filters = params.permit(:status, :priority, :assignee_id, :label_id, :q, :repository).to_h.symbolize_keys
      filters.delete(:status) unless filters[:status].in?(Task::STATUSES)
      query = filters.delete(:q).to_s.strip.presence
      filters[:q] = query if query
      filters
    end

    def assign_task_repositories
      ids = @repository ? [@repository.id] : Array(task_params[:repository_ids]).reject(&:blank?).uniq
      @task.repositories = @owner.repositories.active.where(id: ids)
      return true if @task.repositories.size == ids.size

      @task.errors.add(:repositories, :invalid)
      false
    end

    def assign_task_assignee
      value = params.dig(:task, :assignee).to_s
      type, id = value.split(":", 2)
      @task.assignee = @owner if type == "User" && id == @owner.id
      return true if value.blank? || @task.assignee.present?

      @task.errors.add(:assignee, :invalid)
      false
    end

    def save_labels
      ids = Array(params.dig(:task, :label_ids)).reject(&:blank?).uniq
      labels = Label.where(repository_id: @task.repository_ids, id: ids)
      unless labels.size == ids.size
        @task.errors.add(:labels, :invalid)
        return false
      end
      @task.labels = labels
    rescue ActiveRecord::RecordInvalid => error
      @task.errors.add(:base, error.record.errors.full_messages.to_sentence)
      false
    end

    def persist_task_and_labels
      Task.transaction do
        raise ActiveRecord::Rollback unless @task.save && save_labels
      end
      @task.errors.empty?
    end

    def agent_provider_configured?
      @owner.provider_credentials.deepseek.exists?
    end

    def load_form_options
      @filtered_repository = filtered_repository
      @assignee_counts = @owner.tasks.assignee_status_counts
      @repositories = @owner.repositories.active.order(:name).select(&:initialized?)
      @labels = Label.where(repository: @repositories).includes(:repository).order(:name)
    end
  end
end
