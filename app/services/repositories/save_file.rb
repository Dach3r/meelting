module Repositories
  # Commits one text file change built with git plumbing: an edit, a rename, or a new file. The
  # commit goes on the branch, which must still point where it did when the file was loaded, or on
  # a new branch that starts from that same commit. When the file changed upstream since it was
  # loaded, nothing is written and the result carries :conflict.
  class SaveFile
    Result = Data.define(:status, :commit, :branch, :path)

    FILE_MODE = "100644".freeze
    SHA_FORMAT = /\A([0-9a-f]{40}|[0-9a-f]{64})\z/
    RESERVED_SEGMENTS = %w[. .. .git].freeze
    MAX_PATH_BYTES = 1024

    def self.call(repository, **)
      new(repository, **).call
    end

    def self.default_summary(path:, original_path: nil)
      if original_path.blank?
        I18n.t("file_edits.default_summary.create", path: path)
      elsif original_path == path
        I18n.t("file_edits.default_summary.update", path: path)
      else
        I18n.t("file_edits.default_summary.rename", from: original_path, to: path)
      end
    end

    def initialize(repository, user:, branch:, path:, content:, base_commit:, original_path: nil,
      summary: nil, description: nil, new_branch: nil)
      @repository = repository
      @user = user
      @branch = branch
      @path = path
      @content = content
      @base_commit = base_commit
      @original_path = original_path.presence
      @summary = summary
      @description = description
      @new_branch = new_branch.presence
    end

    def call
      return result(:invalid_path) unless valid_path?

      git.with_lock { save }
    rescue Repository::Git::Error => error
      Rails.error.report(error, handled: true)
      result(:failed)
    end

    private

    attr_reader :repository, :user, :branch, :path, :content, :base_commit, :original_path, :summary, :description, :new_branch

    def save
      head = git.branch_commit(branch) or return result(:unknown_branch)
      return result(:conflict) if original_path && !unchanged_since_base?(head)
      return result(:path_taken) if path != original_path && git.object_type(head, path)
      return result(:invalid_path) if parent_is_file?(head)

      return result(:invalid_branch) if new_branch && !git.valid_branch_name?(new_branch)
      return result(:branch_taken) if new_branch && git.branch?(new_branch)

      tree = git.tree_with_files(head, writes: { path => [file_mode(head), text] }, removals: renamed? ? [original_path] : [])
      return result(:no_changes) if tree == git.commit_tree_sha(head)

      commit = git.commit_tree(tree, message: commit_message, author: author, committer: committer, parents: [head])
      if new_branch
        git.create_ref("refs/heads/#{new_branch}", commit)
      else
        git.move_branch(branch, commit, head)
      end
      repository.record_push
      result(:saved, commit: commit, branch: new_branch || branch)
    end

    def valid_path?
      return false if path.blank? || path.bytesize > MAX_PATH_BYTES || path.start_with?("/") || path.end_with?("/")

      path.split("/", -1).none? { |segment_| segment_.empty? || segment_.include?("\0") || RESERVED_SEGMENTS.include?(segment_) }
    end

    def unchanged_since_base?(head)
      return false unless base_commit.to_s.match?(SHA_FORMAT)

      base = git.blob_at(base_commit, original_path)
      base.present? && base == git.blob_at(head, original_path)
    end

    def renamed?
      original_path.present? && original_path != path
    end

    def parent_is_file?(head)
      segments = path.split("/")
      (1...segments.size).any? { |index_| git.object_type(head, segments.first(index_).join("/")) == "blob" }
    end

    def file_mode(head)
      original_path ? git.file_mode(head, original_path) : FILE_MODE
    end

    # Browsers submit textarea line breaks as CRLF; files are stored with LF.
    def text
      content.to_s.gsub(/\r\n?/, "\n")
    end

    def commit_message
      subject = summary.to_s.strip.presence || self.class.default_summary(path: path, original_path: original_path)
      body = description.to_s.strip
      body.present? ? "#{subject}\n\n#{body}" : subject
    end

    def author
      Repository::Git::Identity.new(name: user.full_name, email: user.email_address)
    end

    def committer
      Repository::Git::Identity.new(**Rails.configuration.x.git_committer)
    end

    def result(status, commit: nil, branch: nil)
      Result.new(status: status, commit: commit, branch: branch || self.branch, path: path)
    end

    def git
      repository.git
    end
  end
end
