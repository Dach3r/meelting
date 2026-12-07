module TaskListing
  extend ActiveSupport::Concern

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
    @filter_labels = Label.where(repository_id: @owner.repositories_visible_to(Current.user).select(:id)).includes(:repository).sort_by { |label| [label.repository.name, label.name] }
    @has_tasks = @selected_task.present? || @tasks.load.any? || (@task_filters.any? && base_tasks.exists?)
    @can_manage_tasks = task_owner?
  end

  def filtered_repository
    slug = filter_params[:repository]
    @owner.repositories_visible_to(Current.user).find_by!(slug: slug) if slug.present?
  end

  def filter_params
    filters = params.permit(:status, :priority, :assignee_id, :label_id, :q, :repository).to_h.symbolize_keys
    filters.delete(:status) unless filters[:status].in?(Task::STATUSES)
    query = filters.delete(:q).to_s.strip.presence
    filters[:q] = query if query
    filters
  end
end
