module Users
  class TasksController < ApplicationController
    include TaskOwnerScoped

    before_action :require_task_owner, only: %i[new create cancel]

    def index
      return redirect_to user_tasks_path(@owner.username, **filter_params.merge(repository: @repository.slug)) if @repository

      load_task_list
      raise ActiveRecord::RecordNotFound if !task_owner? && !@filtered_repository && visible_tasks.none?
    end

    def show
      @task = find_task(params[:id])
      return redirect_to user_task_path(@owner.username, @task, **filter_params.merge(repository: @repository.slug)) if @repository

      @agent_runs = @task.agent_runs.order(created_at: :desc).limit(10).to_a if task_owner?
      @agent_provider_configured = agent_provider_configured? if task_owner?
      @selected_task = @task
      load_task_list
      render :index
    end

    def new
      return redirect_to new_user_task_path(@owner.username, repository: @repository.slug) if @repository

      load_form_options
      @task = @owner.tasks.new(repositories: [@filtered_repository].compact)
      restore_draft
    end

    def create
      @task = @owner.tasks.new(task_params.except(:repository_ids))
      if assign_task_repositories && assign_task_assignee && persist_task_and_labels
        if params[:draft_revision].present?
          @owner.task_draft&.clear_through(params[:draft_revision].to_s.to_i)
        end
        redirect_to user_task_path(@owner.username, @task), notice: t("tasks.created"), status: :see_other
      else
        @draft_revision = params[:draft_revision].to_s.to_i
        load_form_options
        render :new, status: :unprocessable_entity
      end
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
      params.expect(task: [:title, :description, :status, :priority, repository_ids: []])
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
      @task.assignee = resolve_assignee(type, id)
      if @task.assignee.is_a?(Agent) && !agent_provider_configured?
        @task.errors.add(:assignee, t("tasks.agent_provider_required"))
        return false
      end

      return true if value.blank? || @task.assignee.present?

      @task.errors.add(:assignee, :invalid)
      false
    end

    def resolve_assignee(type, id)
      case type
      when "User" then @owner if id == @owner.id
      when "Agent" then @owner.agents.find_by(id: id)
      end
    end

    def restore_draft
      draft = TaskDraft.create_or_find_by!(user: @owner)
      draft.with_lock { draft.created! if draft.submitted? } if draft.submitted?
      @draft_revision = draft.revision
      return unless draft.created? && draft.values.present?

      values = draft.values
      @draft_step = draft.step
      @task.assign_attributes(values.slice("title", "description", "status", "priority"))
      @task.repositories = @repositories.select { |repository| Array(values["repository_ids"]).include?(repository.id) }
      @task.labels = @labels.where(repository_id: @task.repository_ids, id: Array(values["label_ids"]))
      @task.assignee = resolve_assignee(*values["assignee"].to_s.split(":", 2).values_at(0, 1))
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
      @agent_provider_configured = agent_provider_configured?
      @filtered_repository = filtered_repository
      @agents = @owner.agents.order(:name)
      @repositories = @owner.repositories.active.order(:name).select(&:initialized?)
      @labels = Label.where(repository: @repositories).includes(:repository).order(:name)
    end
  end
end
