module Molecules
  module Modal
    class Component < ViewComponent::Base
      SIZES = { md: "max-w-lg", lg: "max-w-2xl" }.freeze

      def initialize(id:, title:, headless: false, size: :md, **html_options)
        @id = id
        @title = title
        @headless = headless
        @size = size
        @html_options = html_options
      end

      private

      attr_reader :id, :title, :headless, :size, :html_options

      def dialog_classes
        class_names("m-auto w-[calc(100%-2rem)] rounded-[28px] border border-line bg-surface p-0 text-ink backdrop:bg-black/60", SIZES.fetch(size))
      end
    end
  end
end
