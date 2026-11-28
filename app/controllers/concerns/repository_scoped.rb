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
    params[:ref].presence || repository.default_branch
  end

  def find_blob(repository)
    sha = repository.commit_for(requested_ref(repository))
    bytes = sha && repository.git.blob_at(sha, params[:path])
    raise ActiveRecord::RecordNotFound unless bytes

    Repository::Blob.new(path: params[:path], bytes: bytes)
  end

  def load_code_view(path: nil)
    @tree = Repositories::ListTree.call(@repository, ref: requested_ref(@repository), path: path) or raise ActiveRecord::RecordNotFound
    @branches = @repository.git.branches
    @tags_count = @repository.git.tags_count
    @repository_size = @repository.disk_size
    @git_token = Current.user.access_tokens.longest_lived_for_git if repository_owner?
  end
end
