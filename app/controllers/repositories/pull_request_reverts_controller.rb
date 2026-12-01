module Repositories
  class PullRequestRevertsController < ApplicationController
    include RepositoryScoped

    def create
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository_owner?

      pull_request = @repository.pull_requests.find(params[:pull_request_id])
      result = RevertPullRequestMerge.call(pull_request, user: Current.user)
      kind = result == :reverted ? :notice : :alert
      merge = @repository.git.pull_request_merge_commit(pull_request.id) if params[:from] == "commit"
      destination = if merge
        repository_commit_diff_path(@repository.user.username, @repository.slug, merge)
      else
        repository_pull_request_path(@repository.user.username, @repository.slug, pull_request)
      end
      redirect_to destination, status: :see_other, flash: { kind => t("pull_requests.revert_results.#{result}") }
    end
  end
end
