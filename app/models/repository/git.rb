require "open3"
require "tmpdir"

class Repository
  class Git
    Error = Class.new(StandardError)
    Entry = Data.define(:mode, :type, :sha, :name)
    Comparison = Data.define(:base, :target, :source)
    Identity = Data.define(:name, :email)
    Commit = Data.define(:sha, :author_name, :author_email, :authored_at, :subject, :parents) do
      def initialize(sha:, author_name:, author_email:, authored_at:, subject:, parents: [])
        super
      end

      def merge?
        parents.size > 1
      end

      def short_sha
        sha.first(7)
      end

      def subject_parts
        match = subject.match(CONVENTIONAL_SUBJECT)
        match ? [match[:gitmoji], match[:type], match[:description]] : [nil, nil, subject]
      end
    end

    Ref = Data.define(:name, :kind, :commit) do
      def tag?
        kind == :tag
      end
    end

    CONVENTIONAL_SUBJECT = /\A(?:(?<gitmoji>[\p{Extended_Pictographic}\p{Emoji_Modifier}\u{FE0F}\u{200D}]+|:[a-z0-9_+-]+:)\s+)?(?<type>[a-z]+(?:\([^)]*\))?!?:)\s+(?<description>.+)\z/
    COMMIT_FORMAT = %w[%H %an %ae %at %P %s].join("%x00")
    SNAPSHOT_PREFIX = "commit:".freeze
    SNAPSHOT_REF = /\Acommit:([0-9a-f]{40}|[0-9a-f]{64})\z/
    REF_PREFIXES = { branch: "refs/heads/", tag: "refs/tags/" }.freeze
    REF_FIELDS = %w[objectname authorname authoremail authordate:unix parent subject].freeze
    PULL_REQUEST_REFS = "refs/meelting/pull-requests/".freeze
    PULL_REQUEST_REVERT_REFS = "#{PULL_REQUEST_REFS}reverts/".freeze
    DIFF_MAX_BYTES = 512.kilobytes
    ARCHIVE_FORMATS = %w[zip tar.gz].freeze
    ARCHIVE_CHUNK_SIZE = 64.kilobytes

    attr_reader :path

    def initialize(path)
      @path = Pathname(path)
    end

    def init_bare(default_branch:)
      git("init", "--quiet", "--bare", "--initial-branch=#{default_branch}", path.to_s, git_dir: false)
    end

    def with_lock
      lock = acquire_lock
      yield
    ensure
      lock&.close
    end

    def acquire_lock
      lock = File.open("#{path}.lock", File::RDWR | File::CREAT, 0o644)
      lock.flock(File::LOCK_EX)
      lock
    rescue StandardError
      lock&.close
      raise
    end

    def has_refs?
      git("for-each-ref", "--count=1", "--format=%(refname)").present?
    end

    def ref_snapshot
      git("for-each-ref", "--format=%(refname) %(objectname)")
    end

    def hash_object(content)
      git("hash-object", "-w", "--stdin", stdin: content).strip
    end

    def mktree(entries)
      git("mktree", "-z", stdin: entries.map { |entry_| "#{entry_.mode} #{entry_.type} #{entry_.sha}\t#{entry_.name}\0" }.join).strip
    end

    def commit_tree(tree, message:, author:, committer:, parents: [], date: nil)
      env = {
        "GIT_AUTHOR_NAME" => author.name, "GIT_AUTHOR_EMAIL" => author.email,
        "GIT_COMMITTER_NAME" => committer.name, "GIT_COMMITTER_EMAIL" => committer.email
      }
      env.merge!("GIT_AUTHOR_DATE" => date.iso8601, "GIT_COMMITTER_DATE" => date.iso8601) if date
      git("commit-tree", tree, *parents.flat_map { |parent_| ["-p", parent_] }, "-m", message, env: env).strip
    end

    def create_ref(ref, sha)
      git("update-ref", ref, sha, "")
    end

    def tree_with_patch(base, patch)
      Dir.mktmpdir("meelting-proposal") do |directory|
        env = { "GIT_INDEX_FILE" => File.join(directory, "index") }
        git("read-tree", base, env: env)
        git("apply", "--cached", "--binary", "-", stdin: patch, env: env)
        tree = git("write-tree", env: env).strip
        raise Error, "proposal has no changes" if tree == git("rev-parse", "#{base}^{tree}").strip

        tree
      end
    end

    def publish_branch(name, sha, target:, base:)
      git("update-ref", "--stdin", stdin: "verify refs/heads/#{target} #{base}\ncreate refs/heads/#{name} #{sha}\n")
    end

    def delete_ref(ref, expected_sha)
      git("update-ref", "-d", ref, expected_sha)
    end

    def move_branch(name, sha, expected_sha)
      git("update-ref", "refs/heads/#{name}", sha, expected_sha)
    end

    # Builds a tree from base (a full object ID) with files written (path => [mode, content]) and
    # paths removed. Removal goes through --index-info because bare repositories have no work tree.
    def tree_with_files(base, writes: {}, removals: [])
      Dir.mktmpdir("meelting-edit") do |directory|
        env = { "GIT_INDEX_FILE" => File.join(directory, "index") }
        git("read-tree", base, env: env)
        if removals.any?
          null_sha = "0" * base.length
          git("update-index", "--index-info", env: env, stdin: removals.map { |file_path_| "0 #{null_sha}\t#{file_path_}\n" }.join)
        end
        writes.each do |file_path_, (mode_, content_)|
          git("update-index", "--add", "--cacheinfo", "#{mode_},#{hash_object(content_)},#{file_path_}", env: env)
        end
        git("write-tree", env: env).strip
      end
    end

    def file_mode(commit, file_path)
      mode = git("ls-tree", commit, "--", file_path).split.first
      %w[100644 100755].include?(mode) ? mode : "100644"
    end

    def resolve(ref)
      if ref.to_s.start_with?(SNAPSHOT_PREFIX)
        snapshot = SNAPSHOT_REF.match(ref) or return
        sha = snapshot[1]
        resolved, status = capture("rev-parse", "--verify", "--quiet", "#{sha}^{commit}")
        return sha if status.success? && resolved.strip == sha

        return
      end

      REF_PREFIXES.each_value do |prefix_|
        out, status = capture("rev-parse", "--verify", "--quiet", "#{prefix_}#{ref}^{commit}")
        return out.strip if status.success?
      end
      nil
    end

    def branch?(name)
      capture("rev-parse", "--verify", "--quiet", "refs/heads/#{name}")[1].success?
    end

    def merged_pull_request_ids
      git("for-each-ref", "--format=%(refname:strip=3)", PULL_REQUEST_REFS).split.reject { |ref| ref.include?("/") }.to_set
    end

    def pull_request_merge_commit(id)
      exact_ref("#{PULL_REQUEST_REFS}#{id}")
    end

    def pull_request_id_for_merge(commit)
      git("for-each-ref", "--points-at=#{commit}", "--format=%(refname:strip=3)", PULL_REQUEST_REFS)
        .split.find { |ref| !ref.include?("/") }
    end

    def pull_request_revert_commit(id)
      revert_commit(pull_request_revert_ref(id))
    end

    def pull_request_revert_ref(id)
      "#{PULL_REQUEST_REVERT_REFS}#{id}"
    end

    def commit_revert_ref(sha)
      "#{PULL_REQUEST_REVERT_REFS}commits/#{sha}"
    end

    def revert_commit(ref)
      exact_ref(ref)
    end

    def branches_containing(commit)
      git("for-each-ref", "--contains=#{commit}", "--format=%(refname:strip=2)", REF_PREFIXES.fetch(:branch)).lines.map(&:chomp)
    end

    def publish_revert(branch, target, commit, record_ref:)
      target_ref = "#{REF_PREFIXES.fetch(:branch)}#{branch}"
      commands = [
        "update #{target_ref} #{commit} #{target}",
        "create #{record_ref} #{commit}"
      ]
      git("update-ref", "--stdin", stdin: commands.join("\n") + "\n")
    end

    def commit_tree_sha(commit)
      git("rev-parse", "#{commit}^{tree}").strip
    end

    def merge_tree(target, source)
      out, status = capture("merge-tree", "--write-tree", target, source)
      return out.lines.first.strip if status.success?
      return if status.exitstatus == 1

      raise Error, "git merge-tree failed"
    end

    def publish_pull_request_merge(pull_request, comparison, commit)
      source_ref = "#{REF_PREFIXES.fetch(:branch)}#{pull_request.source_branch}"
      target_ref = "#{REF_PREFIXES.fetch(:branch)}#{pull_request.target_branch}"
      # Publish the branch and merge record in the same ref transaction.
      commands = [
        "verify #{source_ref} #{comparison.source}",
        "update #{target_ref} #{commit} #{comparison.target}",
        "create #{PULL_REQUEST_REFS}#{pull_request.id} #{commit}"
      ]
      git("update-ref", "--stdin", stdin: commands.join("\n") + "\n")
    end

    def branch_commit(name)
      return if name.blank? || name.include?("\0")

      ref = "#{REF_PREFIXES.fetch(:branch)}#{name}"
      return unless capture("check-ref-format", ref, git_dir: false)[1].success?

      exact_ref(ref)
    end

    def compare_branches(target:, source:)
      compare_commits(target: branch_commit(target), source: branch_commit(source))
    end

    def compare_commits(target:, source:)
      base = merge_base(target, source) if target && source
      Comparison.new(base, target, source) if base
    end

    def merge_base(target, source)
      out, status = capture("merge-base", target, source)
      out.strip if status.success?
    end

    def first_branch_name
      prefix = REF_PREFIXES.fetch(:branch)
      refs = git("for-each-ref", "--sort=refname", "--format=%(refname)", prefix)
      refs.force_encoding(Encoding::UTF_8).each_line.find(&:valid_encoding?)&.chomp&.delete_prefix(prefix)
    end

    def point_head_to_branch(name)
      git("symbolic-ref", "HEAD", "#{REF_PREFIXES.fetch(:branch)}#{name}")
    end

    def valid_branch_name?(name)
      return false if name.blank? || name == "HEAD"

      capture("check-ref-format", "--branch", name, git_dir: false)[1].success?
    end

    def ls_tree(treeish)
      git("ls-tree", "-z", treeish).split("\0").map do |line_|
        meta, name = line_.split("\t", 2)
        Entry.new(*meta.split(" "), name)
      end
    end

    def tree_at(commit, dir_path)
      treeish = dir_path.blank? ? "#{commit}^{tree}" : "#{commit}:#{dir_path}"
      out, status = capture("cat-file", "-t", treeish)
      ls_tree(treeish) if status.success? && out.strip == "tree"
    end

    # "tree" or "blob" for a path at a commit, nil when the path does not exist.
    def object_type(commit, file_path)
      out, status = capture("cat-file", "-t", "#{commit}:#{file_path}")
      out.strip if status.success?
    end

    def paths(commit)
      git("ls-tree", "-r", "-z", "--name-only", commit).split("\0")
    end

    def refs
      fields = REF_FIELDS.map { |field_| "%(if)%(*objectname)%(then)%(*#{field_})%(else)%(#{field_})%(end)" }
      out = git("for-each-ref", "--format=#{["%(refname)", *fields].join("%00")}", *REF_PREFIXES.values)
      out.force_encoding(Encoding::UTF_8).scrub.split("\n").filter_map do |line_|
        refname, sha, name, email, time, parents, subject = line_.split("\0", 7)
        next if time.blank?

        kind, prefix = REF_PREFIXES.find { |_, prefix_| refname.start_with?(prefix_) }
        Ref.new(refname.delete_prefix(prefix), kind, Commit.new(sha, name, email, Time.zone.at(time.to_i), subject.to_s, parents.split))
      end
    end

    def ahead_behind(base, commit)
      behind, ahead = git("rev-list", "--left-right", "--count", "#{base}...#{commit}").split.map(&:to_i)
      [ahead, behind]
    end

    def commit_count(commit, file_path = nil)
      git("rev-list", "--count", commit, "--", *file_path.presence).to_i
    end

    def last_commit(commit, file_path = nil)
      log(commit, limit: 1, file_path: file_path).first
    end

    def log(range, limit:, file_path: nil, skip: 0)
      out = git("log", "-n", limit.to_s, "--skip=#{skip}", "--format=#{COMMIT_FORMAT}", range, "--", *file_path.presence)
      out.force_encoding(Encoding::UTF_8).scrub.split("\n").map do |line_|
        sha, name, email, time, parents, subject = line_.split("\0", 6)
        Commit.new(sha, name, email, Time.zone.at(time.to_i), subject.to_s, parents.split)
      end
    end

    def authored_since(commit, time)
      out = git("log", "--since=#{time.iso8601}", "--format=%at%x00%an", commit)
      out.force_encoding(Encoding::UTF_8).scrub.split("\n").map do |line_|
        time_, name = line_.split("\0", 2)
        [Time.zone.at(time_.to_i), name.to_s]
      end
    end

    def authored_by_since(commit, email, time)
      out = git("log", "--since=#{time.iso8601}", "--format=%at%x00%ae", commit)
      out.force_encoding(Encoding::UTF_8).scrub.split("\n").filter_map do |line_|
        time_, author_email = line_.split("\0", 2)
        Time.zone.at(time_.to_i) if author_email == email
      end
    end

    def cat_blob(sha)
      git("cat-file", "blob", sha)
    end

    def blob_at(commit, file_path, max_bytes: nil)
      out, status = capture("rev-parse", "--verify", "--quiet", "#{commit}:#{file_path}")
      return unless status.success?

      sha = out.strip
      return unless git("cat-file", "-t", sha).strip == "blob"
      return if max_bytes && git("cat-file", "-s", sha).to_i > max_bytes

      cat_blob(sha)
    end

    def blob_at_following_symlinks(commit, file_path, max_bytes:)
      out, status = capture("cat-file", "--batch-check", "--follow-symlinks", "-z", stdin: "#{commit}:#{file_path}\0")
      return unless status.success?

      match = out.match(/\A([0-9a-f]{40}|[0-9a-f]{64}) blob (\d+)\n\z/)
      return unless match && match[2].to_i <= max_bytes

      cat_blob(match[1])
    end

    def commit_parent(sha)
      commit_parents(sha).first
    end

    def commit_parents(sha)
      git("rev-list", "--parents", "-n", "1", sha).split.drop(1)
    end

    def commit_diff(sha, paths: [], context: 3)
      first_parent = commit_parent(sha)
      revisions = first_parent ? [first_parent, sha] : ["--root", sha]
      diff_between(*revisions, paths: paths, context: context)
    end

    def diff_between(*revisions, paths: [], context: 3)
      stream("diff-tree", "--no-commit-id", "-r", "-p", "--no-color", "--no-ext-diff", "--no-textconv",
        "--find-renames", "-l1000", "--numstat", "-z", "--unified=#{context}", *revisions, "--",
        *paths.map { |path_| ":(literal)#{path_}" }) do |stdin_, stdout_, process_|
        stdin_.close
        stdout_.binmode
        patch = stdout_.read(DIFF_MAX_BYTES + 1).to_s
        truncated = patch.bytesize > DIFF_MAX_BYTES
        stdout_.close
        raise Error, "git diff-tree failed" unless process_.value.success? || truncated

        Repository::Diff.new(patch.byteslice(0, DIFF_MAX_BYTES), truncated: truncated)
      end
    end

    def archive(commit, format:, prefix:)
      raise ArgumentError, "unknown archive format #{format}" unless ARCHIVE_FORMATS.include?(format)

      stream("archive", "--format=#{format}", "--prefix=#{prefix}", commit) do |stdin_, stdout_, process_|
        stdin_.close
        stdout_.binmode
        while (chunk = stdout_.read(ARCHIVE_CHUNK_SIZE))
          yield chunk
        end

        raise Error, "git archive failed" unless process_.value.success?
      end
    end

    private

    def exact_ref(ref)
      out, status = capture("show-ref", "--hash", "--verify", ref)
      out.strip if status.success?
    end

    def git(*args, stdin: nil, env: {}, git_dir: true)
      out, status, err = capture(*args, stdin: stdin, env: env, git_dir: git_dir)
      raise Error, "git #{args.first} failed: #{err.strip}" unless status.success?

      out
    end

    def stream(*args, &)
      Open3.popen2("git", "--git-dir=#{path}", *args, err: File::NULL, &)
    end

    def capture(*args, stdin: nil, env: {}, git_dir: true)
      command = ["git", *(git_dir ? ["--git-dir=#{path}"] : []), *args]
      out, err, status = Open3.capture3(env, *command, stdin_data: stdin.to_s, binmode: true)
      [out, status, err]
    end
  end
end
