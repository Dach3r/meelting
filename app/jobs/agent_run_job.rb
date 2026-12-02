class AgentRunJob < ApplicationJob
  queue_as :agent_runs

  def perform(run_id, expire: false)
    run = AgentRun.find_by(id: run_id)
    return unless run
    return expire_interrupted_run(run) if expire

    claimed = run.with_lock do
      if run.queued?
        run.update!(status: :running, started_at: Time.current)
        true
      end
    end

    return unless claimed

    begin
      expiration = AgentRuns::Sandbox::DEADLINE + 1.minute
      watchdog = self.class.set(wait: expiration).perform_later(run.id, expire: true)
      raise AgentRuns::Sandbox::Failure, "queue_unavailable" unless watchdog

      task = run.task
      repository = run.repository
      credential = task.user.provider_credentials.deepseek.first
      agent = task.assignee
      unless !task.canceled? && agent.is_a?(Agent) && agent.user_id == task.user_id && repository && repository.user_id == task.user_id &&
          !repository.archived_at? && task.task_repositories.exists?(repository_id: repository.id) && credential
        raise AgentRuns::Sandbox::Failure, "unavailable"
      end

      result = AgentRuns::Sandbox.new(run, credential.api_key).call
      run.update!(**result, finished_at: Time.current)
    rescue ActiveJob::EnqueueError
      run.update!(status: :failed, failure_reason: "queue_unavailable", finished_at: Time.current)
    rescue AgentRuns::Sandbox::Failure => error
      run.update!(status: :failed, failure_reason: error.message, finished_at: Time.current)
    rescue StandardError => error
      Rails.logger.error("Agent run #{run_id} failed (#{error.class})")
      run.update!(status: :failed, failure_reason: "unexpected", finished_at: Time.current)
    end
  end

  private

  def expire_interrupted_run(run)
    run.with_lock do
      if run.running? && run.started_at <= AgentRuns::Sandbox::DEADLINE.ago
        run.update!(status: :failed, failure_reason: "timeout", finished_at: Time.current)
      end
    end
  end
end
