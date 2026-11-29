module Molecules
  module Brand
    class Component < ViewComponent::Base
      TONES = {
        light: { name: "text-ink", brace: "text-brand", dot: "bg-brand", mark: "bg-ink" },
        dark: { name: "text-ink", brace: "text-brand", dot: "bg-brand", mark: "bg-ink" }
      }.freeze

      def initialize(tone: :dark, compact: false)
        @tone = TONES.fetch(tone)
        @compact = compact
      end

      private

      attr_reader :tone, :compact

      def name_parts
        ApplicationHelper::APP_NAME.downcase.split("i", 2)
      end
    end
  end
end
