module Repositories
  class SectionsController < ApplicationController
    include RepositoryScoped

    layout -> { params[:section] == "settings" ? "settings" : "application" }

    PHASES = { "code" => 1, "tasks" => 2, "agents" => 3, "actions" => 3, "settings" => 2, "runs" => 3, "memory" => 4 }.freeze

    def show
      @repository = find_repository
      @section = params[:section]
      @phase = PHASES.fetch(@section)
      @empty = !@repository.initialized?

      if @empty && !repository_home? && !(@section == "settings" && repository_owner?)
        redirect_to repository_path(@repository.user.username, @repository.slug)
      elsif @section == "code" && !@empty
        load_code_view
      end
    end

    private

    def repository_home?
      @section == "code" && request.path_parameters.values_at(:commit_id, :branch_name).all?(&:blank?) && params[:ref].blank?
    end
  end
end
