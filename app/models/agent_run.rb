class AgentRun < ApplicationRecord
  belongs_to :task
  belongs_to :repository, optional: true
  belongs_to :pull_request, optional: true

  enum :status, %w[queued running succeeded failed].index_with(&:itself), validate: true

  validates :prompt, presence: true, length: { maximum: 50_000 }
  validates :test_command, presence: true, length: { maximum: 1_000 }
  validates :base_commit, format: { with: /\A(?:[0-9a-f]{40}|[0-9a-f]{64})\z/ }

  def ready_for_review?
    succeeded? && test_exit_code == 0 && diff.present? && repository_id.present? && !task.canceled?
  end

  scope :active, -> { where(status: %w[queued running]) }
end
