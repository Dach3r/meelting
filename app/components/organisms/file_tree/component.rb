module Organisms
  module FileTree
    # The collapsible panel beside the Code view: branch menu, file finder and the tree of the
    # repository with the folders on the way to the current path opened.
    class Component < ViewComponent::Base
      INDENT = 18
      INSET = 6

      def initialize(repository:, ref:, refs:, nodes:, owner: false, collapsed: false)
        @repository = repository
        @ref = ref
        @refs = refs
        @nodes = nodes
        @owner = owner
        @collapsed = collapsed
      end

      private

      attr_reader :repository, :ref, :refs, :nodes, :owner, :collapsed

      def node_href(node)
        node.tree? ? helpers.repository_code_path(repository, ref: ref, path: node.path) : helpers.repository_file_path(repository, node.path, ref: ref)
      end

      def indent(node)
        "padding-left: #{(node.depth * INDENT) + INSET}px"
      end
    end
  end
end
