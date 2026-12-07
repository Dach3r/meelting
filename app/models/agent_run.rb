class AgentRun < ApplicationRecord
  belongs_to :task
  belongs_to :repository, optional: true
  belongs_to :pull_request, optional: true

  enum :status, %w[queued running succeeded failed].index_with(&:itself), validate: true

  validates :prompt, presence: true, length: { maximum: 50_000 }
  validates :test_command, presence: true, length: { maximum: 1_000 }
  validates :base_commit, format: { with: /\A(?:[0-9a-f]{40}|[0-9a-f]{64})\z/ }

  scope :active, -> { where(status: %w[queued running]) }

  after_commit -> { broadcast_refresh_to(task) }

  def profile_names
    agent_profiles.map do |profile|
      name = profile.fetch("name")
      if profile.key?("slug")
        Agent.display_name(profile.fetch("slug"), fallback: name)
      else
        Agent.display_name(name)
      end
    end
  end

  def execution_prompt
    return prompt if agent_profiles.empty?

    profiles = agent_profiles.map { |profile| profile.fetch("instructions") }.join("\n\n")
    <<~PROMPT
      Work on the task in one OpenCode execution, using the selected profiles as complementary perspectives.
      Use only the capabilities and profiles provided. Do not claim separate executions, delegation or independent review.

      Read the repository guidance and trace the affected behavior before acting.
      Respect the requested deliverable and scope. For analysis or review only, return findings without editing files.
      For implementation, resolve shared contracts before editing dependent components and return one coherent proposal.
      Preserve existing behavior outside the task. Use reversible assumptions where practical and surface material unresolved decisions.
      Verify the highest-risk parts of the outcome using available checks. Distinguish observed results from checks that were skipped or blocked.
      Report the outcome first, then material findings, verification and remaining decisions, in the user's language.

      # Selected profiles

      #{profiles}

      # Task

      #{prompt}
    PROMPT
  end

  def ready_for_review?
    succeeded? && test_exit_code == 0 && diff.present? && repository_id.present? && !task.canceled?
  end
end
