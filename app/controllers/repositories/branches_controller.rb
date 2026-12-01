module Repositories
  class BranchesController < ApplicationController
    include RepositoryScoped

    before_action :require_authentication, only: :create

    def index
      @repository = find_repository
      @branches = @repository.initialized? ? Repositories::ListRefs.call(@repository).reject(&:tag?) : []
      load_branch_details
    end

    def create
      @repository = find_owned_repository
      result = Repositories::CreateBranch.call(@repository, name: branch_params[:name], from: branch_params[:from])

      if result.success?
        redirect_to repository_branch_path(@repository.user.username, @repository.slug, result.name), status: :see_other
      else
        message = t(".#{result.error}", name: result.name)
        respond_to do |format|
          format.turbo_stream { render turbo_stream: turbo_stream.update("branch_menu_error", message), status: :unprocessable_entity }
          format.html { redirect_to helpers.repository_code_path(@repository, ref: branch_params[:from]), alert: message }
        end
      end
    end

    private

    def load_branch_details
      @authors = {}
      @branch_pull_requests = {}
      return if @branches.empty?

      @authors = Repositories::ResolveAuthors.call(@branches.flat_map { |branch_| [branch_.commit, *branch_.exclusive] })
      @branch_pull_requests = latest_pull_requests_by_branch
    end

    def latest_pull_requests_by_branch
      merged_ids = @repository.git.merged_pull_request_ids
      pull_requests = @repository.pull_requests.order(:created_at, :id).to_a
      numbers = pull_requests.each.with_index(1).to_h { |pull_request_, number_| [pull_request_.id, number_] }
      pull_requests.reverse.uniq(&:source_branch).to_h do |pull_request_|
        [pull_request_.source_branch, { pull_request: pull_request_, number: numbers.fetch(pull_request_.id), status: pull_request_.status(merged_ids) }]
      end
    end

    def find_owned_repository
      raise ActiveRecord::RecordNotFound unless params[:username] == Current.user.username

      Current.user.repositories.active.find_by!(slug: params[:repository_slug])
    end

    def branch_params
      params.expect(branch: %i[name from])
    end
  end
end
