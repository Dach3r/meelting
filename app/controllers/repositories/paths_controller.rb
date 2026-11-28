module Repositories
  class PathsController < ApplicationController
    include RepositoryScoped

    def index
      repository = find_repository
      sha = repository.commit_for(requested_ref(repository)) or raise ActiveRecord::RecordNotFound

      render json: repository.git.paths(sha).map { |path_| path_.force_encoding(Encoding::UTF_8).scrub }
    end
  end
end
