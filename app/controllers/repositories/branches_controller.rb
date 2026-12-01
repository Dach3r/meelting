module Repositories
  class BranchesController < ApplicationController
    include RepositoryScoped

    before_action :require_authentication, only: :create

    def index
      @repository = find_repository
      @branches = @repository.initialized? ? @repository.git.refs.reject(&:tag?) : []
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

    def find_owned_repository
      raise ActiveRecord::RecordNotFound unless params[:username] == Current.user.username

      Current.user.repositories.active.find_by!(slug: params[:repository_slug])
    end

    def branch_params
      params.expect(branch: %i[name from])
    end
  end
end
