module Repositories
  class PullRequestsController < ApplicationController
    include RepositoryScoped

    before_action :set_repository
    before_action :require_repository_access
    before_action :require_repository_owner, only: %i[new create]
    before_action :require_initialized_repository, except: :show
    before_action :load_branches, only: %i[new create]

    def index
      @merged_ids = @repository.git.merged_pull_request_ids
      @pull_requests = @repository.pull_requests.order(created_at: :desc, id: :desc)
    end

    def show
      @pull_request = @repository.pull_requests.find(params[:id])
      @merge_commit = @repository.git.pull_request_merge_commit(@pull_request.id)
      @comparison = @pull_request.comparison(merge_commit: @merge_commit)
      @diff = @repository.git.diff_between(@comparison.base, @comparison.source) if @comparison
      @comments = @pull_request.comments.includes(:user)
    end

    def new
      @pull_request = @repository.pull_requests.new(target_branch: @repository.default_branch)
    end

    def create
      @pull_request = @repository.pull_requests.new(pull_request_params.merge(user: Current.user))
      if @repository.git.with_lock { @pull_request.save }
        redirect_to repository_pull_request_path(@repository.user.username, @repository.slug, @pull_request), status: :see_other
      else
        render :new, status: :unprocessable_entity
      end
    end

    private

    def set_repository
      @repository = find_repository
    end

    def require_repository_access
      raise ActiveRecord::RecordNotFound unless repository_owner? || @repository.visibility_public?
    end

    def require_repository_owner
      raise ActiveRecord::RecordNotFound unless repository_owner?
    end

    def require_initialized_repository
      redirect_to repository_path(@repository.user.username, @repository.slug) unless @repository.initialized?
    end

    def load_branches
      @branches = @repository.git.refs.reject(&:tag?).map(&:name)
    end

    def pull_request_params
      params.expect(pull_request: %i[title description source_branch target_branch])
    end
  end
end
