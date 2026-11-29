module Repositories
  class BlobsController < ApplicationController
    include RepositoryScoped

    before_action { request.format = :html }

    def show
      @repository = find_repository
      @blob = find_blob(@repository)
      @ref = requested_ref(@repository)
      @license = license_for(@blob.path)
      @history = Repositories::ListCommits.call(@repository, ref: @ref, path: @blob.path)
      load_browser(path: @blob.path)
    end

    private

    def license_for(path)
      options = Repository::Git::SNAPSHOT_REF.match?(@ref) ? { sha: @repository.commit_for(@ref) } : {}
      license = Repositories::DetectLicense.call(@repository, **options)
      license if license && !license.other? && license.path == path
    end
  end
end
