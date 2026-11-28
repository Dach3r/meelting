module Repositories
  class TreesController < ApplicationController
    include RepositoryScoped

    before_action { request.format = :html }

    def show
      @repository = find_repository
      load_code_view(path: params[:path])
    end
  end
end
