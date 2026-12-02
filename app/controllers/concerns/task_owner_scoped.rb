module TaskOwnerScoped
  extend ActiveSupport::Concern

  included do
    allow_unauthenticated_access
    before_action :set_task_owner
  end

  private

  def set_task_owner
    @owner = User.find_by!(username: params[:username])
    slug = request.path_parameters[:repository_slug]
    @repository = @owner.repositories_visible_to(Current.user).find_by!(slug: slug) if slug
  end

  def task_owner?
    @owner == Current.user
  end

  def require_task_owner
    return request_authentication unless authenticated?

    raise ActiveRecord::RecordNotFound unless task_owner?
  end

  def visible_tasks
    task_owner? ? @owner.tasks.published : @owner.tasks.publicly_visible
  end

  def find_task(id)
    tasks = visible_tasks
    tasks = tasks.where(id: @repository.task_repositories.select(:task_id)) if @repository
    tasks.includes(:assignee, :labels, :repositories, comments: :user).find(id)
  end
end
