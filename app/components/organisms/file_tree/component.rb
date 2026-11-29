module Organisms
  module FileTree
    # The panel beside the Code view: file filter and the tree of the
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

      def paths_url
        helpers.repository_revision_path(repository, ref, :repository_paths_path, :repository_commit_paths_path)
      end

      def file_url_template
        helpers.repository_file_path(repository, "__path__", ref: ref)
      end
    end
  end
end
