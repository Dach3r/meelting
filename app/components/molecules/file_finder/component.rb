module Molecules
  module FileFinder
    class Component < ViewComponent::Base
      PATH_TOKEN = "__path__".freeze
      KBD = "rounded-[5px] border border-b-2 border-line bg-field px-1.5 font-mono text-[11px] leading-normal text-muted".freeze

      def initialize(repository:, ref:)
        @repository = repository
        @ref = ref
      end

      private

      attr_reader :repository, :ref

      def paths_url
        options = ref == repository.default_branch ? {} : { ref: ref }
        repository_paths_path(repository.user.username, repository.slug, options)
      end

      def preview_template
        repository_preview_path(repository.user.username, repository.slug, PATH_TOKEN, ref: ref)
      end

      def blob_template
        helpers.repository_file_path(repository, PATH_TOKEN, ref: ref)
      end
    end
  end
end
