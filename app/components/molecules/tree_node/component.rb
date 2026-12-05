module Molecules
  module TreeNode
    # One row of the file tree: the folder arrow that opens or closes it, and the link to the path.
    class Component < ViewComponent::Base
      INDENT = 18
      INSET = 6

      with_collection_parameter :node

      def initialize(node:, repository:, ref:, edit_files: false)
        @node = node
        @repository = repository
        @ref = ref
        @edit_files = edit_files
      end

      private

      attr_reader :node, :repository, :ref, :edit_files

      def href
        node.tree? ? helpers.repository_code_path(repository, ref: ref, path: node.path) : helpers.repository_file_link_path(repository, node.path, ref: ref, edit: edit_files)
      end

      def nodes_url
        options = { dir: node.path, **(edit_files ? { edit_files: true } : {}) }
        helpers.repository_revision_path(repository, ref, :repository_tree_nodes_path, :repository_commit_tree_nodes_path, **options)
      end

      def indent
        "padding-left: #{(node.depth * INDENT) + INSET}px"
      end
    end
  end
end
