module AgentRuns
  class Publish
    Rejected = Class.new(StandardError)
    REVIEW_LABEL = "code_review".freeze

    def self.call(run, user:)
      new(run, user).call
    end

    def initialize(run, user)
      @run = run
      @task = run.task
      @repository = run.repository
      @user = user
    end

    def call
      raise Rejected, "publication_unavailable" unless @repository && @task.user_id == @user.id && @repository.user_id == @user.id

      @git = @repository.git
      @branch = "agent/#{@run.id}"
      @git.with_lock do
        begin
          @task.with_lock(requires_new: true) do
            @run.lock!
            @run.pull_request || publish
          end
        rescue StandardError
          remove_new_branch
          raise
        end
      end
    rescue Repository::Git::Error, ActiveRecord::RecordInvalid
      raise Rejected, "publication_failed"
    end

    private

    def publish
      @repository.reload
      unless @run.ready_for_review? && @repository.user_id == @user.id && !@repository.archived_at? &&
          @task.task_repositories.exists?(repository_id: @repository.id)
        raise Rejected, "publication_unavailable"
      end

      target = @run.base_branch || @repository.default_branch
      raise Rejected, "base_changed" unless @git.branch?(target) && @repository.commit_for(target) == @run.base_commit

      tree = @git.tree_with_patch(@run.base_commit, @run.diff)
      identity = Repository::Git::Identity.new(name: @user.full_name, email: @user.email_address)
      sha = @git.commit_tree(tree, message: "Apply agent run #{@run.id}", author: identity, committer: identity,
        parents: [@run.base_commit], date: @run.finished_at || @run.created_at)
      if @git.branch?(@branch)
        raise Rejected, "publication_failed" unless @repository.commit_for(@branch) == sha
      else
        @git.publish_branch(@branch, sha, target: target, base: @run.base_commit)
        @new_branch_sha = sha
      end

      pull_request = @repository.pull_requests.create!(user: @user, title: @task.title,
        description: description, source_branch: @branch, target_branch: target)
      review_label = @user.labels.find_or_create_by!(name: REVIEW_LABEL)
      review_label.repositories << @repository unless review_label.repositories.include?(@repository)
      pull_request.labels << review_label
      @run.update!(pull_request: pull_request)
      pull_request
    end

    def description
      body = I18n.t("agent_runs.pull_request_description", objective: @run.prompt, summary: @run.summary,
        base: @run.base_commit, code: @run.test_exit_code)
      return body if @run.agent_profiles.empty?

      profiles = @run.profile_names.map { |name| "- #{name}" }
      [body, "## #{I18n.t("agent_runs.profiles")}", profiles.join("\n")].join("\n\n")
    end

    def remove_new_branch
      @git.delete_ref("refs/heads/#{@branch}", @new_branch_sha) if @new_branch_sha
    rescue Repository::Git::Error
      Rails.logger.warn("Could not remove unpublished branch for agent run #{@run.id}")
    end
  end
end
