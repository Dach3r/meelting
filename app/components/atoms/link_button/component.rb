module Atoms
  module LinkButton
    class Component < ViewComponent::Base
      BASE = "nb-btn".freeze

      VARIANTS = {
        primary: "bg-forest text-on-forest hover:bg-forest-active",
        secondary: "border-line bg-surface text-ink hover:bg-field",
        soft: "bg-field text-ink hover:bg-cream-line",
        accent: "bg-lime text-on-lime hover:bg-lime/85"
      }.freeze

      SIZES = {
        sm: "h-10 px-4 text-sm",
        md: "h-11 px-5 text-[15px]",
        lg: "h-14 px-6 text-[17px]",
        xl: "h-[58px] px-8 text-[17px]",
        block: "h-16 w-full px-6 text-[17px]"
      }.freeze

      def initialize(href:, variant: :primary, size: :md, **html_options)
        @href = href
        @variant = variant
        @size = size
        @extra_class = html_options.delete(:class)
        @html_options = html_options
      end

      def call
        classes = class_names(BASE, VARIANTS.fetch(@variant), SIZES.fetch(@size), @extra_class)
        return tag.a(content, class: classes, **@html_options) if @href.nil?

        link_to content, @href, class: classes, **@html_options
      end
    end
  end
end
