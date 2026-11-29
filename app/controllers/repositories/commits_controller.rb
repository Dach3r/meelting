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
      @branch_history_paths = branch_history_paths
    end

    private

    def branch_history_paths
      git = @repository.git
      @refs.reject(&:tag?).to_h do |branch|
        path = @history.path.presence
        if path && branch.name != @ref
          kind = Rails.cache.fetch(["repository_path_kind", @repository.id, branch.commit.sha, path]) do
            git.object_type(branch.commit.sha, path)
          end
          path = nil unless kind == @history.kind.to_s
        end
        [branch.name, helpers.repository_history_path(@repository, ref: branch.name, path: path)]
      end
    end

    def snapshot_kinds
      return {} if @history.path.blank?

      git = @repository.git
      @history.commits.to_h { |commit_| [commit_.sha, git.object_type(commit_.sha, @history.path)] }
    end
  end
end
