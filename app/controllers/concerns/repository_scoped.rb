module RepositoryScoped
  extend ActiveSupport::Concern

  private

  def find_repository
    raise ActiveRecord::RecordNotFound unless params[:username] == Current.user.username

    Current.user.repositories.active.find_by!(slug: params[:repository_slug])
  end

  def requested_ref(repository)
    params[:ref].presence || repository.default_branch
  end

  def load_code_view(path: nil)
    @tree = Repositories::ListTree.call(@repository, ref: requested_ref(@repository), path: path) or raise ActiveRecord::RecordNotFound
    @license = Repositories::DetectLicense.call(@repository)
    @branches = @repository.git.branches
    @tags_count = @repository.git.tags_count
    @signals = Workspace::PlaceholderData.repository_signals
    @repository_size = @repository.disk_size
    @git_token = Current.user.access_tokens.longest_lived_for_git
  end
end
