module Repositories
  # One directory of a branch for the Code view: its entries (folders first) with the last
  # commit that touched each, the branch's last commit and its README. Per-entry commits are
  # cached by commit SHA, so a push invalidates them by changing the SHA.
  class ListTree
    README_PATTERN = /\Areadme(\.(md|markdown|txt))?\z/i
    README_MAX_BYTES = 512.kilobytes

    Result = Data.define(:ref, :sha, :path, :entries, :last_commit, :commit_count, :readme, :authors) do
      def root?
        path.blank?
      end
    end
    Entry = Data.define(:name, :path, :kind, :commit) do
      def tree?
        kind == :tree
      end
    end
    Readme = Data.define(:name, :text, :html)

    def self.call(repository, ref:, path: nil)
      new(repository, ref: ref, path: path).call
    end

    def initialize(repository, ref:, path:)
      @repository = repository
      @ref = ref
      @path = path.to_s.delete_prefix("/").delete_suffix("/")
    end

    def call
      sha = repository.commit_for(ref) or return
      raw = git.tree_at(sha, path) or return

      entries = raw.map { |entry_| build_entry(sha, entry_) }.sort_by { |entry_| [entry_.tree? ? 0 : 1, entry_.name] }
      last_commit = git.last_commit(sha, path)
      commits = [last_commit, *entries.map(&:commit)].compact

      Result.new(ref, sha, path, entries, last_commit, cached(sha, :count) { git.commit_count(sha) }, readme(entries, raw), authors(commits))
    end

    private

    attr_reader :repository, :ref, :path

    def git
      @git ||= repository.git
    end

    def build_entry(sha, raw_entry)
      name = raw_entry.name.dup.force_encoding(Encoding::UTF_8).scrub
      entry_path = [path.presence, name].compact.join("/")
      kind = raw_entry.type == "tree" ? :tree : :blob
      Entry.new(name, entry_path, kind, cached(sha, entry_path) { git.last_commit(sha, entry_path) })
    end

    def readme(entries, raw)
      entry = entries.find { |entry_| !entry_.tree? && entry_.name.match?(README_PATTERN) } or return
      blob_sha = raw.find { |raw_| raw_.name.dup.force_encoding(Encoding::UTF_8) == entry.name }.sha
      content = git.cat_blob(blob_sha)
      return if content.bytesize > README_MAX_BYTES

      blob = Repository::Blob.new(path: entry.path, bytes: content)
      html = RenderMarkdown.call(blob.text, repository: repository, ref: ref, path: entry.path) if blob.kind == :markdown
      Readme.new(entry.name, blob.text, html)
    end

    def authors(commits)
      users = User.where(email_address: commits.map(&:author_email).uniq).index_by(&:email_address)
      commits.to_h { |commit_| [commit_.author_email, users[commit_.author_email]&.username || commit_.author_name] }
    end

    def cached(sha, key, &)
      Rails.cache.fetch(["repository_tree", repository.id, sha, key], &)
    end
  end
end
