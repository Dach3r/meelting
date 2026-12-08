module TaskListing
  extend ActiveSupport::Concern

  private

  def load_task_list
    @filtered_repository = filtered_repository
    @task_filters = filter_params
    base_tasks = base_task_scope
    matching_tasks = base_tasks.merge(Task.filter(**@task_filters.except(:status, :repository)))
    @task_status_counts = matching_tasks.group(:status).count
    @tasks = matching_tasks.includes(:assignee, :labels, :repositories).ordered
    @tasks = @tasks.where(status: @task_filters[:status]) if @task_filters[:status]
    @filter_labels = Label.linked_to(@owner.repositories_visible_to(Current.user)).order(:name).to_a
    @has_tasks = @selected_task.present? || @tasks.load.any? || (@task_filters.any? && base_tasks.exists?)
    @can_manage_tasks = task_owner?
  end

  def base_task_scope
    tasks = visible_tasks
    tasks = tasks.where(id: @filtered_repository.task_repositories.select(:task_id)) if @filtered_repository
    tasks
  end

  def listed_task_scope
    scope = base_task_scope.merge(Task.filter(**@task_filters.except(:status, :repository)))
    @task_filters[:status] ? scope.where(status: @task_filters[:status]) : scope
  end

  def filtered_repository
    slug = filter_params[:repository]
    @owner.repositories_visible_to(Current.user).find_by!(slug: slug) if slug.present?
  end

  def filter_params
    filters = params.permit(:status, :priority, :assignee_id, :q, :repository, label_ids: []).to_h.symbolize_keys
    filters.delete(:status) unless filters[:status].in?(Task::STATUSES)
    query = filters.delete(:q).to_s.strip.presence
    filters[:q] = query if query
    filters
  end
end
