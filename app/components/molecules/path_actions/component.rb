module Molecules
  module PathActions
    # The "more actions" menu of a folder: copy its path and download the branch as an archive.
    class Component < ViewComponent::Base
      FORMATS = %w[zip tar.gz].freeze

      def initialize(repository:, ref:, path:)
        @repository = repository
        @ref = ref
        @path = path
      end

      private

      attr_reader :repository, :ref, :path

      def archive_path(format)
        helpers.repository_archive_path(repository.user.username, repository.slug, "#{ref}.#{format}")
      end
    end
  end
end
