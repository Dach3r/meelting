module Molecules
  module RepositorySummary
    class Component < ViewComponent::Base
      VARIANTS = {
        row: "flex flex-col gap-1.5 border-b border-line py-5",
        card: "flex flex-col gap-2.5 rounded-[18px] border border-line bg-field p-5"
      }.freeze

      def initialize(repository:, href: nil, variant: :row)
        @repository = repository
        @href = href
        @variant = variant
      end

      private

      attr_reader :repository, :href

      def classes
        VARIANTS.fetch(@variant)
      end

      def card?
        @variant == :card
      end

      def visibility_icon
        repository.visibility_public? ? :globe : :lock
      end
    end
  end
end
