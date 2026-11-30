module Repositories
  class PullRequestMergesController < ApplicationController
    include RepositoryScoped

    def create
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository_owner?

      pull_request = @repository.pull_requests.find(params[:pull_request_id])
      review = params.expect(merge: %i[target source])
      result = MergePullRequest.call(pull_request, user: Current.user, reviewed_target: review[:target], reviewed_source: review[:source])
      kind = result == :merged ? :notice : :alert
      redirect_to repository_pull_request_path(@repository.user.username, @repository.slug, pull_request),
        status: :see_other, flash: { kind => t("pull_requests.merge_results.#{result}") }
    end
  end
end
