module Repositories
  # The file tree beside the Code view: every top-level entry, with the folders on the way to
  # the current path opened. Cached by commit SHA, so a push invalidates it.
  class ListFileTree
    Node = Data.define(:name, :path, :kind, :depth, :open, :current) do
      def tree?
        kind == :tree
      end
    end

    def self.call(repository, ref:, path: nil, dir: nil)
      new(repository, ref: ref, path: path, dir: dir).call
    end

    def initialize(repository, ref:, path:, dir:)
      @repository = repository
      @ref = ref
      @path = path.to_s.delete_prefix("/").delete_suffix("/")
      @dir = dir&.delete_prefix("/")&.delete_suffix("/")
    end

    def call
      sha = repository.commit_for(ref) or return []
      return Rails.cache.fetch(["repository_file_tree_dir", repository.id, sha, dir]) { children(sha) } if dir

      Rails.cache.fetch(["repository_file_tree", repository.id, sha, path]) { walk(sha, "", 0) }
    end

    private

    attr_reader :repository, :ref, :path, :dir

    def children(sha)
      nodes_at(sha, dir, dir.split("/").size)
    end

    def walk(sha, parent, depth)
      nodes_at(sha, parent, depth).flat_map do |node_|
        [node_, *(node_.open ? walk(sha, node_.path, depth + 1) : [])]
      end
    end

    def nodes_at(sha, parent, depth)
      entries = repository.git.tree_at(sha, parent) or return []
      nodes = entries.map do |entry_|
        name = entry_.name.dup.force_encoding(Encoding::UTF_8).scrub
        node_path = [parent.presence, name].compact.join("/")
        kind = entry_.type == "tree" ? :tree : :blob
        Node.new(name, node_path, kind, depth, kind == :tree && open?(node_path), node_path == path)
      end
      nodes.sort_by { |node_| [node_.tree? ? 0 : 1, node_.name] }
    end

    def open?(node_path)
      path.present? && (path == node_path || path.start_with?("#{node_path}/"))
    end
  end
end
