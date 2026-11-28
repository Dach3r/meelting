module Molecules
  module BlobHeader
    class Component < ViewComponent::Base
      def initialize(repository:, blob:, ref:)
        @repository = repository
        @blob = blob
        @ref = ref
      end

      private

      attr_reader :repository, :blob, :ref

      def stats
        [(t("repositories.blob.lines", count: blob.lines.size) if blob.text?), helpers.number_to_human_size(blob.size), (blob.lexer.title if blob.text? && blob.lexer)].compact
      end
    end
  end
end
