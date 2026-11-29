module Repositories
  class CommitsController < ApplicationController
    include RepositoryScoped

    before_action { request.format = :html }

    def index
      @repository = find_repository
      @ref = requested_ref(@repository)
      @history = Repositories::ListCommits.call(@repository, ref: @ref, path: params[:path], page: params[:page]) or raise ActiveRecord::RecordNotFound
      @snapshot_kinds = snapshot_kinds
      load_browser(path: @history.path)
    end

    private

    def snapshot_kinds
      return {} if @history.path.blank?

      git = @repository.git
      @history.commits.to_h { |commit_| [commit_.sha, git.object_type(commit_.sha, @history.path)] }
    end
  end
end
