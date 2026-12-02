module Molecules
  module NavItem
    class Component < ViewComponent::Base
      renders_one :trailing

      def initialize(label:, href:, icon:, current: false, muted: false, compact: false)
        @label = label
        @href = href
        @icon = icon
        @current = current
        @muted = muted
        @compact = compact
      end

      private

      attr_reader :label, :href, :icon, :current, :muted, :compact

      def classes
        class_names(
          "group/nav-item flex items-center gap-3.5 rounded-xl border px-4 text-[15px] font-semibold",
          compact ? "h-[46px]" : "h-[50px]",
          current ? "border-cream-line bg-shell-active text-ink dark:text-lime" : (muted ? "border-transparent text-forest-muted hover:bg-shell-active" : "border-transparent text-ink hover:bg-shell-active")
        )
      end

      def icon_classes
        class_names("size-[22px] shrink-0 group-hover/nav-item:text-current dark:group-hover/nav-item:text-current", current ? "text-lime-deep dark:text-lime" : "text-forest-muted")
      end
    end
  end
end
