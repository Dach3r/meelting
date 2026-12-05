module Molecules
  module BlobHeader
    class Component < ViewComponent::Base
      def initialize(repository:, blob:, ref:, editable: false)
        @repository = repository
        @blob = blob
        @ref = ref
        @editable = editable && blob.text?
      end

      private

      attr_reader :repository, :blob, :ref, :editable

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
