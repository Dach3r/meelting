module Repositories
  class CommitRevertsController < ApplicationController
    include RepositoryScoped

    def create
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository_owner?

      merge = @repository.commit_for(requested_ref(@repository)) or raise ActiveRecord::RecordNotFound
      branch = params.expect(:branch).to_s
      result = RevertMerge.call(@repository, merge: merge, branch: branch, user: Current.user)
      kind = result == :reverted ? :notice : :alert
      redirect_to repository_commit_diff_path(@repository.user.username, @repository.slug, merge),
        status: :see_other, flash: { kind => t("pull_requests.revert_results.#{result}") }
    end
  end
end
