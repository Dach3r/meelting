module Molecules
  module RepositoryDocuments
    class Component < ViewComponent::Base
      def initialize(documents:)
        @documents = documents
      end

      def render?
        documents.any?
      end

      private

      attr_reader :documents

      def grid_columns
        %w[grid-cols-1 grid-cols-2 grid-cols-3 grid-cols-4 grid-cols-5].fetch(documents.size - 1)
      end

      def label(document)
        return t("repositories.code.identified_license", license: document.spdx_id) if document.spdx_id.present?

        t("repositories.code.#{document.kind}")
      end
    end
  end
end
