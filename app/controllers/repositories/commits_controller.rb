module Repositories
  class CommitsController < ApplicationController
    include RepositoryScoped

    before_action { request.format = :html }

    def index
      @repository = find_repository
      @ref = requested_ref(@repository)
      @history = Repositories::ListCommits.call(@repository, ref: @ref, path: params[:path], page: params[:page]) or raise ActiveRecord::RecordNotFound
      load_browser(path: @history.path)
    end
  end
end
