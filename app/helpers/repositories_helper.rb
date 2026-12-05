require "shellwords"

module RepositoriesHelper
  def repository_commit_age(authored_at)
    now = Time.current
    return t("repositories.code.just_now") if authored_at > now - 1.minute

    t("repositories.code.ago", time: distance_of_time_in_words(authored_at + 30.seconds, now))
  end

  def repository_short_age(time)
    seconds = Time.current - time
    scope = "repositories.branch_menu.short_ago"
    duration = case seconds
    when ...1.hour then t("#{scope}.minutes", count: [(seconds / 1.minute).floor, 1].max)
    when ...1.day then t("#{scope}.hours", count: (seconds / 1.hour).floor)
    when ...30.days then t("#{scope}.days", count: (seconds / 1.day).floor)
    when ...365.days then t("#{scope}.months", count: (seconds / 30.days).floor)
    else t("#{scope}.years", count: (seconds / 365.days).floor)
    end
    t("repositories.branch_menu.updated", time: duration)
  end

  BRANCH_STALE_AFTER = 30.days

  def repository_branch_status(ref, pull_request_entry)
    if ref.default
      :default
    elsif pull_request_entry&.fetch(:status) == :merged
      :merged
    elsif ref.commit.authored_at < BRANCH_STALE_AFTER.ago
      :stale
    else
      :active
    end
  end

  def repository_header_action_class
    "inline-flex h-[38px] items-center gap-2 rounded-full border border-line bg-field px-4 text-sm font-semibold whitespace-nowrap hover:bg-chip"
  end

  def repository_branch_code_path(repository, branch)
    if branch == "compare"
      repository_code_path(repository, ref: branch)
    else
      repository_branch_path(repository.user.username, repository.slug, branch)
    end
  end

  def repository_branch_comparison_path(repository, source: nil, target: nil, back_url: nil)
    path = compare_repository_branches_path(repository.user.username, repository.slug)
    query = []
    query << "#{URI.encode_www_form_component(source)}...#{URI.encode_www_form_component(target)}" if source && target
    query << { back_url: back_url }.to_query if back_url
    query.empty? ? path : "#{path}?#{query.join("&")}"
  end

  def repository_code_path(repository, ref:, path: nil)
    if path.blank?
      return repository_revision_path(repository, ref, :repository_path, :repository_commit_snapshot_path)
    end

    repository_revision_path(repository, ref, :repository_tree_path, :repository_commit_tree_path, path)
  end

  def repository_changes_path(repository, sha)
    repository_commit_diff_path(repository.user.username, repository.slug, sha, back_url: request.fullpath)
  end

  def repository_snapshot_path(repository, commit, path:, kind:)
    ref = "#{Repository::Git::SNAPSHOT_PREFIX}#{commit.sha}"
    repository_browse_path(repository, ref: ref, path: path, kind: kind)
  end

  def repository_browse_path(repository, ref:, path:, kind:)
    return repository_file_path(repository, path, ref: ref) if kind.to_s == "blob"

    repository_code_path(repository, ref: ref, path: (path if kind.to_s == "tree"))
  end

  def repository_editable_ref?(repository, refs, ref)
    repository.writable_by?(Current.user) && refs.any? { |candidate_| !candidate_.tag? && candidate_.name == ref }
  end

  def repository_new_file_link_path(repository, ref:, directory: nil)
    owner_and_slug = [repository.user.username, repository.slug]
    directory.present? ? repository_new_file_path(*owner_and_slug, directory, ref: ref) : repository_new_file_path(*owner_and_slug, ref: ref)
  end

  def repository_file_path(repository, path, ref:)
    repository_revision_path(repository, ref, :repository_blob_path, :repository_commit_blob_path, path)
  end

  def repository_file_link_path(repository, path, ref:, edit: false)
    return repository_file_path(repository, path, ref: ref) unless edit

    repository_edit_file_path(repository.user.username, repository.slug, path, ref: ref)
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

  def repository_ssh_url(repository)
    host = Rails.configuration.x.ssh_host
    return unless host

    URI::Generic.build(
      scheme: "ssh", userinfo: Rails.configuration.x.ssh_user, host: host, port: Rails.configuration.x.ssh_port,
      path: "/#{repository.user.username}/#{repository.slug}.git"
    ).to_s
  end
end
