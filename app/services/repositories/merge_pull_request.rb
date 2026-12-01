module Repositories
  class MergePullRequest
    def self.call(pull_request, user:, reviewed_target:, reviewed_source:)
      repository = pull_request.repository
      git = repository.git

      git.with_lock do
        return :already_merged if git.pull_request_merge_commit(pull_request.id)

        return :closed if pull_request.reload.closed_at?

        comparison = pull_request.comparison
        return :unavailable unless comparison
        return :stale unless comparison.target == reviewed_target && comparison.source == reviewed_source
        return :no_changes if comparison.source == comparison.base

        tree = git.merge_tree(comparison.target, comparison.source)
        return :conflict unless tree

        author = Repository::Git::Identity.new(name: user.full_name, email: user.email_address)
        committer = Repository::Git::Identity.new(**Rails.configuration.x.git_committer)
        subject = "Merge pull request ##{pull_request.id} from #{repository.user.username}/#{pull_request.source_branch}"
        message = "#{subject}\n\n#{pull_request.title}"
        commit = git.commit_tree(tree, message: message, author: author, committer: committer,
          parents: [comparison.target, comparison.source])

        git.publish_pull_request_merge(pull_request, comparison, commit)
        repository.record_push
        :merged
      end
    rescue Repository::Git::Error
      :failed
    end
  end
end
