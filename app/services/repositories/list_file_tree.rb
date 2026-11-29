module Repositories
  # The file tree beside the Code view: every top-level entry, with the folders on the way to
  # the current path opened. Cached by commit SHA, so a push invalidates it.
  class ListFileTree
    Node = Data.define(:name, :path, :kind, :depth, :open, :current) do
      def tree?
        kind == :tree
      end
    end

    def self.call(repository, ref:, path: nil)
      new(repository, ref: ref, path: path).call
    end

    def initialize(repository, ref:, path:)
      @repository = repository
      @ref = ref
      @path = path.to_s.delete_prefix("/").delete_suffix("/")
    end

    def call
      sha = repository.commit_for(ref) or return []
      Rails.cache.fetch(["repository_file_tree", repository.id, sha, path]) { walk(sha, "", 0) }
    end

    private

    attr_reader :repository, :ref, :path

    def walk(sha, dir, depth)
      entries = repository.git.tree_at(sha, dir) or return []
      nodes = entries.map do |entry_|
        name = entry_.name.dup.force_encoding(Encoding::UTF_8).scrub
        node_path = [dir.presence, name].compact.join("/")
        kind = entry_.type == "tree" ? :tree : :blob
        Node.new(name, node_path, kind, depth, kind == :tree && open?(node_path), node_path == path)
      end
      nodes.sort_by { |node_| [node_.tree? ? 0 : 1, node_.name] }.flat_map do |node_|
        [node_, *(node_.open ? walk(sha, node_.path, depth + 1) : [])]
      end
    end

    def open?(node_path)
      path == node_path || path.start_with?("#{node_path}/")
    end
  end
end
