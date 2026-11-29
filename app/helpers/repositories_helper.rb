module RepositoriesHelper
  def repository_code_path(repository, ref:, path: nil)
    options = ref_options(repository, ref)
    return repository_path(repository.user.username, repository.slug, options) if path.blank?

    repository_tree_path(repository.user.username, repository.slug, path, options)
  end

  def repository_snapshot_path(repository, commit, path:, kind:)
    ref = "#{Repository::Git::SNAPSHOT_PREFIX}#{commit.sha}"
    return repository_file_path(repository, path, ref: ref) if kind == "blob"

    repository_code_path(repository, ref: ref, path: (path if kind == "tree"))
  end

  def repository_file_path(repository, path, ref:)
    repository_blob_path(repository.user.username, repository.slug, path, ref_options(repository, ref))
  end

  def repository_history_path(repository, ref:, path: nil)
    repository_commits_path(repository.user.username, repository.slug, path.presence, ref_options(repository, ref))
  end

  def repository_raw_file_path(repository, path, ref:, download: false)
    repository_raw_path(repository.user.username, repository.slug, path, **ref_options(repository, ref), **(download ? { download: 1 } : {}))
  end

  def repository_remote_url(repository)
    URI.join(root_url, "#{repository.user.username}/#{repository.slug}.git").to_s
  end

  private

  def ref_options(repository, ref)
    ref == repository.default_branch ? {} : { ref: ref }
  end
end
