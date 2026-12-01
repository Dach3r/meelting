module Repositories
  class TasksController < ApplicationController
    include RepositoryScoped

    before_action :set_repository
    before_action :require_repository_owner, only: %i[new create edit update]
    before_action :require_public_repository, only: %i[index show]
    before_action :set_task, only: %i[show edit update]

    def index
      @tasks = @repository.tasks.includes(:assignee, :labels).merge(Task.filter(**filter_params)).ordered
      @can_manage_tasks = repository_owner?
      @agents = @can_manage_tasks ? @repository.user.agents.order(:name) : []
      @labels = @repository.labels.order(:name)
      @selected_task = @tasks.detect { |task_| task_.id == params[:selected].to_s } || @tasks.first
      ActiveRecord::Associations::Preloader.new(records: [@selected_task], associations: { comments: :user }).call if @selected_task
    end

    def show
      @can_manage_tasks = repository_owner?
      @comment = @task.comments.new
    end

    def new
      @task = @repository.tasks.new
      load_form_options
    end

    def create
      @task = @repository.tasks.new(task_params)
      if assign_task_assignee && persist_task_and_labels
        redirect_to repository_task_path(@repository.user.username, @repository.slug, @task), notice: t("tasks.created")
      else
        load_form_options
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      load_form_options
    end

    def update
      @task.assign_attributes(task_params)
      if assign_task_assignee && persist_task_and_labels
        redirect_to repository_task_path(@repository.user.username, @repository.slug, @task), notice: t("tasks.updated")
      else
        load_form_options
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_repository
      @repository = find_repository
    end

    def require_repository_owner
      unless authenticated?
        request_authentication
        return
      end

      raise ActiveRecord::RecordNotFound unless @repository.user == Current.user
    end

    def require_public_repository
      raise ActiveRecord::RecordNotFound unless repository_owner? || @repository.visibility_public?
    end

    def set_task
      @task = @repository.tasks.includes(:assignee, :labels, comments: :user).find(params[:id])
    end

    def task_params
      params.expect(task: %i[title description status priority])
    end

    def filter_params
      params.permit(:status, :priority, :assignee_id, :label_id).to_h.symbolize_keys
    end

    def assign_task_assignee
      value = params.dig(:task, :assignee).to_s
      type, id = value.split(":", 2)
      @task.assignee = case type
      when "User" then @repository.user if id == @repository.user_id
      when "Agent" then @repository.user.agents.find_by(id: id)
      end
      return true if value.blank? || @task.assignee.present?

      @task.errors.add(:assignee, :invalid)
      false
    end

    def save_labels
      names = params.dig(:task, :labels).to_s.split(",").map(&:strip).reject(&:blank?).uniq(&:downcase)
      ids = Array(params.dig(:task, :label_ids)).reject(&:blank?).uniq
      labels = @repository.labels.where(id: ids)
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

    def load_form_options
      @agents = @repository.user.agents.order(:name)
      @labels = @repository.labels.order(:name)
    end
  end
end
