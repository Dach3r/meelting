module Repositories
  class PullRequestRevertsController < ApplicationController
    include RepositoryScoped

    def create
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository_owner?

      pull_request = @repository.pull_requests.find(params[:pull_request_id])
      merge = @repository.git.pull_request_merge_commit(pull_request.id)
      result = RevertMerge.call(@repository, merge: merge, branch: pull_request.target_branch, user: Current.user, pull_request: pull_request)
      kind = result == :reverted ? :notice : :alert
      destination = if merge && params[:from] == "commit"
        repository_commit_diff_path(@repository.user.username, @repository.slug, merge)
      else
        repository_pull_request_path(@repository.user.username, @repository.slug, pull_request)
      end
      redirect_to destination, status: :see_other, flash: { kind => t("pull_requests.revert_results.#{result}") }
    end
  end
end
