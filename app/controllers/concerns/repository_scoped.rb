module RepositoryScoped
  extend ActiveSupport::Concern

  included do
    allow_unauthenticated_access
    before_action :resume_session
    helper_method :repository_owner?
  end

  private

  def find_repository
    owner = User.find_by!(username: params[:username])
    owner.repositories_visible_to(Current.user).find_by!(slug: params[:repository_slug])
  end

  def repository_owner?
    @repository.present? && @repository.user == Current.user
  end

  def requested_ref(repository)
    return "#{Repository::Git::SNAPSHOT_PREFIX}#{request.path_parameters[:commit_id]}" if request.path_parameters[:commit_id]

    request.path_parameters[:branch_name] || params[:ref].presence || repository.default_branch
  end

  def find_blob(repository)
    sha = repository.commit_for(requested_ref(repository))
    bytes = sha && repository.git.blob_at(sha, params[:path])
    raise ActiveRecord::RecordNotFound unless bytes

    Repository::Blob.new(path: params[:path], bytes: bytes)
  end

  def load_code_view(path: nil)
    @tree = Repositories::ListTree.call(@repository, ref: requested_ref(@repository), path: path) or raise ActiveRecord::RecordNotFound
    load_browser(path: path)
    @git_token = Current.user.access_tokens.longest_lived_for_git if repository_owner?
  end

  def load_browser(path:)
    ref = requested_ref(@repository)
    @refs = Repositories::ListRefs.call(@repository)
    @file_tree = Repositories::ListFileTree.call(@repository, ref: ref, path: path)
  end
end
