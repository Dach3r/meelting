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
        return [helpers.number_to_human_size(blob.size)] unless blob.text?

        [t("repositories.blob.lines", count: blob.lines.size), t("repositories.blob.sloc", count: blob.lines.count(&:present?)), helpers.number_to_human_size(blob.size)]
      end

      def language
        blob.lexer.title if blob.text? && blob.lexer
      end
    end
  end
end
