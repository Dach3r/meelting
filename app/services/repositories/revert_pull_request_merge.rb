module Repositories
  class RevertPullRequestMerge
    def self.call(pull_request, user:)
      repository = pull_request.repository
      git = repository.git

      git.with_lock do
        merge = git.pull_request_merge_commit(pull_request.id)
        return :unavailable unless merge
        return :already_reverted if git.pull_request_revert_commit(pull_request.id)

        target = git.branch_commit(pull_request.target_branch)
        return :unavailable unless target && git.merge_base(target, merge) == merge

        parents = git.commit_parents(merge)
        return :unavailable unless parents.size == 2

        author = Repository::Git::Identity.new(name: user.full_name, email: user.email_address)
        committer = Repository::Git::Identity.new(**Rails.configuration.x.git_committer)
        message = "Revert merge of pull request ##{pull_request.id}\n\nThis reverts commit #{merge}."

        # Restore the first parent's tree with the merge itself as the three-way base.
        inverse = git.commit_tree(git.commit_tree_sha(parents.first), message: message, author: author,
          committer: committer, parents: [merge])
        tree = git.merge_tree(target, inverse)
        return :conflict unless tree
        return :no_changes if tree == git.commit_tree_sha(target)

        commit = git.commit_tree(tree, message: message, author: author, committer: committer, parents: [target])
        git.publish_pull_request_revert(pull_request, target, commit)
        repository.record_push
        :reverted
      end
    rescue Repository::Git::Error
      :failed
    end
  end
end
