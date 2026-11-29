module RepositoriesHelper
  def repository_code_path(repository, ref:, path: nil)
    if path.blank?
      return repository_revision_path(repository, ref, :repository_path, :repository_commit_snapshot_path)
    end

    repository_revision_path(repository, ref, :repository_tree_path, :repository_commit_tree_path, path)
  end

  def repository_changes_path(repository, sha)
    repository_commit_diff_path(repository.user.username, repository.slug, sha)
  end

  def repository_snapshot_path(repository, commit, path:, kind:)
    ref = "#{Repository::Git::SNAPSHOT_PREFIX}#{commit.sha}"
    return repository_file_path(repository, path, ref: ref) if kind == "blob"

    repository_code_path(repository, ref: ref, path: (path if kind == "tree"))
  end

  def repository_file_path(repository, path, ref:)
    repository_revision_path(repository, ref, :repository_blob_path, :repository_commit_blob_path, path)
  end

  def repository_history_path(repository, ref:, path: nil, page: nil)
    repository_revision_path(repository, ref, :repository_commits_path, :repository_commit_history_path, path.presence, **(page ? { page: page } : {}))
  end

  def repository_raw_file_path(repository, path, ref:, download: false)
    repository_revision_path(repository, ref, :repository_raw_path, :repository_commit_raw_path, path, **(download ? { download: 1 } : {}))
  end

  def repository_download_path(repository, ref:, format:)
    if (snapshot = Repository::Git::SNAPSHOT_REF.match(ref))
      return repository_commit_archive_path(repository.user.username, repository.slug, snapshot[1], format)
    end

    repository_archive_path(repository.user.username, repository.slug, "#{ref}.#{format}")
  end

  def repository_revision_path(repository, ref, ref_route, commit_route, *segments, **options)
    owner_and_slug = [repository.user.username, repository.slug]
    if (snapshot = Repository::Git::SNAPSHOT_REF.match(ref))
      return public_send(commit_route, *owner_and_slug, snapshot[1], *segments, options)
    end

    options[:ref] = ref unless ref == repository.default_branch
    public_send(ref_route, *owner_and_slug, *segments, options)
  end

  def repository_remote_url(repository)
    URI.join(root_url, "#{repository.user.username}/#{repository.slug}.git").to_s
  end
end
