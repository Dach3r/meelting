module AgentRuns
  class Submit
    Rejected = Class.new(StandardError)

    def self.call(task, test_command:)
      run = task.with_lock do
        raise Rejected, "unavailable" if task.created? || task.canceled? || !task.assignee.is_a?(Agent) || task.assignee.user_id != task.user_id
        raise Rejected, "already_active" if task.agent_runs.active.exists?
        raise Rejected, "missing_credential" unless task.user.provider_credentials.deepseek.exists?

        repositories = task.repositories.to_a
        repository = repositories.first
        unless repositories.one? && repository.user_id == task.user_id && !repository.archived_at? && (commit = repository.head_sha)
          raise Rejected, "repository_required"
        end

        task.agent_runs.create!(
          repository: repository, base_branch: repository.default_branch, base_commit: commit, prompt: [task.title, task.description].join("\n\n"),
          test_command: test_command.to_s.strip
        )
      end

      begin
        job = AgentRunJob.perform_later(run.id)
        raise ActiveJob::EnqueueError unless job
      rescue ActiveJob::EnqueueError
        run.update!(status: :failed, failure_reason: "queue_unavailable", finished_at: Time.current)
      end
      run
    rescue ActiveRecord::RecordInvalid => error
      raise Rejected, error.record.errors.include?(:prompt) ? "invalid_prompt" : "invalid_test_command"
    end
  end
end
