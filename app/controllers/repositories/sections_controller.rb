module Repositories
  class SectionsController < ApplicationController
    include RepositoryScoped

    PHASES = { "code" => 1, "issues" => 2, "pull_requests" => 2, "agents" => 3, "actions" => 3, "settings" => 2, "runs" => 3, "memory" => 4 }.freeze

    def show
      @repository = find_repository
      @section = params[:section]
      @phase = PHASES.fetch(@section)
      return unless @section == "code"

      @empty = request.path_parameters.values_at(:commit_id, :branch_name).all?(&:blank?) && params[:ref].blank? && !@repository.initialized?
      load_code_view unless @empty
    end
  end
end
