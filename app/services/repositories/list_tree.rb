module Repositories
  # One directory of a branch for the Code view: its entries (folders first) with the last
  # commit that touched each, the directory's last commit and commit count, and its documentation.
  # Per-entry commits are cached by commit SHA, so a push invalidates them by changing the SHA.
  class ListTree
    README_PATTERN = /\Areadme(\.(md|markdown|txt))?\z/i
    CONTRIBUTING_PATTERN = /\Acontributing(\.(md|markdown|txt))?\z/i
    DOCUMENT_MAX_BYTES = 512.kilobytes

    Result = Data.define(:ref, :sha, :path, :entries, :last_commit, :commit_count, :documents, :authors) do
      def root?
        path.blank?
      end
    end
    Entry = Data.define(:name, :path, :kind, :commit) do
      def tree?
        kind == :tree
      end
    end
    Document = Data.define(:kind, :name, :text, :html, :spdx_id)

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

      Result.new(ref, sha, path, entries, last_commit, cached(sha, :count, path) { git.commit_count(sha, path) }, documents(sha, raw), ResolveAuthors.call(commits))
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

    def documents(sha, raw)
      files = raw.select { |entry_| %w[100644 100755 120000].include?(entry_.mode) }.sort_by(&:name)
      candidates = {
        readme: files.find { |file_| file_.name.match?(README_PATTERN) },
        contributing: files.find { |file_| file_.name.match?(CONTRIBUTING_PATTERN) },
        license: DetectLicense.best_candidate(files),
        agent: files.find { |file_| file_.name.casecmp?("AGENT.md") },
        claude: files.find { |file_| file_.name.casecmp?("CLAUDE.md") }
      }
      candidates.filter_map { |kind_, file_| build_document(sha, kind_, file_) if file_ }
    end

    def build_document(sha, kind, file)
      file_path = [path.presence, file.name].compact.join("/")
      content = if file.mode == "120000"
        git.blob_at_following_symlinks(sha, file_path, max_bytes: DOCUMENT_MAX_BYTES)
      else
        git.cat_blob(file.sha)
      end
      return if content.nil? || content.bytesize > DOCUMENT_MAX_BYTES

      blob = Repository::Blob.new(path: file_path, bytes: content)
      return unless blob.text?

      if blob.kind == :markdown
        anchor_namespace = kind unless kind == :readme
        html = RenderMarkdown.call(blob.text, repository: repository, ref: ref, path: file_path, anchor_namespace: anchor_namespace)
      end
      spdx_id = DetectLicense.identify(file, content).spdx_id if kind == :license
      Document.new(kind, file.name, blob.text, html, spdx_id)
    end

    def cached(sha, *key, &)
      Rails.cache.fetch(["repository_tree", repository.id, sha, *key], &)
    end
  end
end
