module Organisms
  module BlobViewer
    class Component < ViewComponent::Base
      def initialize(repository:, blob:, ref:)
        @repository = repository
        @blob = blob
        @ref = ref
      end

      private

      attr_reader :repository, :blob, :ref

      def raw_path
        helpers.repository_raw_file_path(repository, blob.path, ref: ref)
      end
    end
  end
end
