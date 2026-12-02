class TaskRepository < ApplicationRecord
  belongs_to :task
  belongs_to :repository

  validate :repository_belongs_to_task_owner

  private

  def repository_belongs_to_task_owner
    return if task.nil? || repository.nil? || task.user_id == repository.user_id

    errors.add(:repository, :invalid)
  end
end
