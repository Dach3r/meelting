class TaskAgent < ApplicationRecord
  belongs_to :task
  belongs_to :account_agent

  validate :activation_belongs_to_task_owner

  private

  def activation_belongs_to_task_owner
    if task && account_agent && task.user_id != account_agent.user_id
      errors.add(:account_agent, :invalid)
    end
  end
end
