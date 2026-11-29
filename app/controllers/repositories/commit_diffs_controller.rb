module Repositories
  class CommitDiffsController < ApplicationController
    include RepositoryScoped

    def show
      @repository = find_repository
      @ref = requested_ref(@repository)
      sha = @repository.commit_for(@ref) or raise ActiveRecord::RecordNotFound
      git = @repository.git
      @commit = git.last_commit(sha)
      @diff = git.commit_diff(sha)
    end
  end
end
