module Repositories
  class RevertMerge
    def self.available?(repository, **options)
      call(repository, **options, preview: true) == :available
    end

    def self.call(repository, merge:, branch:, user:, pull_request: nil, preview: false)
      return :unavailable unless merge

      git = repository.git
      record_ref = pull_request ? git.pull_request_revert_ref(pull_request.id) : git.commit_revert_ref(merge)

      git.with_lock do
        return :unavailable if !pull_request && git.pull_request_id_for_merge(merge)
        return :already_reverted if git.revert_commit(record_ref)

        target = git.branch_commit(branch)
        return :unavailable unless target && git.merge_base(target, merge) == merge

        parents = git.commit_parents(merge)
        return :unavailable unless parents.size > 1

        author = Repository::Git::Identity.new(name: user.full_name, email: user.email_address)
        committer = Repository::Git::Identity.new(**Rails.configuration.x.git_committer)
        subject = pull_request ? "Revert merge of pull request ##{pull_request.id}" : "Revert merge #{merge.first(7)}"
        message = "#{subject}\n\nThis reverts commit #{merge}."

        # Restore the first parent's tree with the merge itself as the three-way base.
        inverse = git.commit_tree(git.commit_tree_sha(parents.first), message: message, author: author,
          committer: committer, parents: [merge])
        tree = git.merge_tree(target, inverse)
        return :conflict unless tree
        return :no_changes if tree == git.commit_tree_sha(target)
        return :available if preview

        commit = git.commit_tree(tree, message: message, author: author, committer: committer, parents: [target])
        git.publish_revert(branch, target, commit, record_ref: record_ref)
        repository.record_push
        :reverted
      end
    rescue Repository::Git::Error
      :failed
    end
  end
end
