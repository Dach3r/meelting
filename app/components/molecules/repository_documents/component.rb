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

      def label(document)
        return t("repositories.code.identified_license", license: document.spdx_id) if document.spdx_id.present?

        t("repositories.code.#{document.kind}")
      end
    end
  end
end
