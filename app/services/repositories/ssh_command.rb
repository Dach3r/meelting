module Repositories
  class SshCommand
    COMMAND = /\A(git-upload-pack|git-receive-pack) '\/?([a-z][a-z0-9_]{2,38})\/([a-z0-9][a-z0-9._-]{0,99})\.git'\z/
    KEY_ID = /\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/

    def self.call(key_id:, command:, protocol: nil)
      new(key_id, command, protocol).call
    end

    def initialize(key_id, command, protocol)
      @key_id = key_id
      @command = command.to_s.b
      @protocol = protocol
    end

    def call
      return false unless KEY_ID.match?(@key_id)

      key = SshKey.find_by(id: @key_id)
      return false unless key

      if @command.empty?
        warn "Meelting: SSH authentication succeeded. Use Git to access a repository."
        return false
      end

      match = COMMAND.match(@command)
      return false unless match

      service, username, slug = match.captures
      push = service == "git-receive-pack"
      repository = GitAccess.call(username: username, slug: slug, user: key.user, push: push)
      return false unless repository&.git_path&.directory?

      return run_git(service, repository) unless push

      repository.git.with_lock do
        # Authorization can change while another push holds the lock.
        key = SshKey.find_by(id: @key_id)
        next false unless key && GitAccess.call(username: username, slug: slug, user: key.user, push: true) == repository
        next false unless repository.git_path.directory?

        before = repository.git.ref_snapshot
        success = run_git(service, repository)
        repository.record_push if success && repository.git.ref_snapshot != before
        success
      end
    end

    private

    def run_git(service, repository)
      env = { "PATH" => "/usr/local/bin:/usr/bin:/bin" }
      env["GIT_PROTOCOL"] = @protocol if %w[version=0 version=1 version=2].include?(@protocol)
      system(env, "git", "-c", "transfer.hideRefs=#{Repository::Git::PULL_REQUEST_REFS}",
        service.delete_prefix("git-"), repository.git_path.to_s, unsetenv_others: true)
    end
  end
end
