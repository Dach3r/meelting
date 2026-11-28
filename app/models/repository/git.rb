require "open3"

class Repository
  # Thin wrapper over the git CLI for one bare repository. Arguments are always passed
  # as an array, never through a shell.
  class Git
    Error = Class.new(StandardError)
    Entry = Data.define(:mode, :type, :sha, :name)
    Identity = Data.define(:name, :email)
    Commit = Data.define(:sha, :author_name, :author_email, :authored_at, :subject) do
      def short_sha
        sha.first(7)
      end
    end

    COMMIT_FORMAT = %w[%H %an %ae %at %s].join("%x00")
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
      File.open("#{path}.lock", File::RDWR | File::CREAT, 0o644) do |file_|
        file_.flock(File::LOCK_EX)
        yield
      end
    end

    def hash_object(content)
      git("hash-object", "-w", "--stdin", stdin: content).strip
    end

    def mktree(entries)
      git("mktree", "-z", stdin: entries.map { |entry_| "#{entry_.mode} #{entry_.type} #{entry_.sha}\t#{entry_.name}\0" }.join).strip
    end

    def commit_tree(tree, message:, author:, committer:, parents: [])
      env = {
        "GIT_AUTHOR_NAME" => author.name, "GIT_AUTHOR_EMAIL" => author.email,
        "GIT_COMMITTER_NAME" => committer.name, "GIT_COMMITTER_EMAIL" => committer.email
      }
      git("commit-tree", tree, *parents.flat_map { |parent_| ["-p", parent_] }, "-m", message, env: env).strip
    end

    def create_ref(ref, sha)
      git("update-ref", ref, sha, "")
    end

    def resolve(branch)
      out, status = capture("rev-parse", "--verify", "--quiet", "refs/heads/#{branch}^{commit}")
      out.strip if status.success?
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

    def paths(commit)
      git("ls-tree", "-r", "-z", "--name-only", commit).split("\0")
    end

    def branches
      git("for-each-ref", "--format=%(refname:short)", "refs/heads").split("\n").sort
    end

    def tags_count
      git("for-each-ref", "--format=%(refname)", "refs/tags").count("\n")
    end

    def commit_count(commit)
      git("rev-list", "--count", commit).to_i
    end

    def last_commit(commit, file_path = nil)
      out = git("log", "-1", "--format=#{COMMIT_FORMAT}", commit, "--", *file_path.presence)
      return if out.blank?

      sha, name, email, time, subject = out.chomp.force_encoding(Encoding::UTF_8).scrub.split("\0", 5)
      Commit.new(sha, name, email, Time.zone.at(time.to_i), subject.to_s)
    end

    def cat_blob(sha)
      git("cat-file", "blob", sha)
    end

    def blob_at(commit, file_path)
      out, status = capture("rev-parse", "--verify", "--quiet", "#{commit}:#{file_path}")
      return unless status.success?

      sha = out.strip
      cat_blob(sha) if git("cat-file", "-t", sha).strip == "blob"
    end

    def size_bytes
      counts = git("count-objects", "-v").lines.to_h { |line_| line_.split(":", 2).map(&:strip) }
      (counts["size"].to_i + counts["size-pack"].to_i) * 1.kilobyte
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
