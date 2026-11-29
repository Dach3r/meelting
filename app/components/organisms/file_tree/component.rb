module Organisms
  module FileTree
    # The panel beside the Code view: branch menu, file finder and the tree of the
    # repository with the folders on the way to the current path opened.
    class Component < ViewComponent::Base
      def initialize(repository:, ref:, refs:, nodes:, owner: false)
        @repository = repository
        @ref = ref
        @refs = refs
        @nodes = nodes
        @owner = owner
      end

      private

      attr_reader :repository, :ref, :refs, :nodes, :owner
    end
  end
end
