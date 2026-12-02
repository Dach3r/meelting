class AgentRun < ApplicationRecord
  belongs_to :task
  belongs_to :repository, optional: true
  belongs_to :pull_request, optional: true

  enum :status, %w[queued running succeeded failed].index_with(&:itself), validate: true

  validates :prompt, presence: true, length: { maximum: 50_000 }
  validates :test_command, presence: true, length: { maximum: 1_000 }
  validates :base_commit, format: { with: /\A(?:[0-9a-f]{40}|[0-9a-f]{64})\z/ }

  def execution_prompt
    return prompt if agent_profiles.empty?

    profiles = agent_profiles.map { |profile| profile.fetch("instructions") }.join("\n\n")
    <<~PROMPT
      Apply the selected profiles together in one OpenCode execution. They provide perspectives for this task.
      The runner supplies no separate specialist executions or automatic profile selection.
      Respect the requested deliverable. For analysis or review only, report findings without editing files.
      When implementation is requested, agree on shared contracts before editing their consumers and return one proposal.
      Describe what was verified for each selected profile.

      #{profiles}

      # Task

      #{prompt}
    PROMPT
  end

  def ready_for_review?
    succeeded? && test_exit_code == 0 && diff.present? && repository_id.present? && !task.canceled?
  end

  scope :active, -> { where(status: %w[queued running]) }
end
