module Molecules
  module UserMenu
    class Component < ViewComponent::Base
      THEME_ICONS = { system: :monitor, light: :sun, dark: :moon }.freeze

      ROW_CLASSES = "flex h-11 w-full cursor-pointer items-center gap-3 rounded-xl px-3 text-left text-sm font-medium".freeze
      ITEM_CLASSES = "#{ROW_CLASSES} text-ink hover:bg-field".freeze
      SIGN_OUT_CLASSES = "#{ROW_CLASSES} text-danger hover:bg-danger-soft".freeze

      def initialize(user:, compact: false)
        @user = user
        @compact = compact
      end

      private

      attr_reader :user, :compact

      def initial
        user.initials.first
      end

      def theme
        user.theme.to_sym
      end

      def next_theme
        themes = THEME_ICONS.keys
        themes[(themes.index(theme) + 1) % themes.size]
      end

      def theme_icon
        THEME_ICONS.fetch(theme)
      end

      def theme_name(value)
        t("navbar.themes.#{value}")
      end

      def details_classes
        class_names("group/user-menu relative", compact ? nil : "rounded-2xl")
      end

      def summary_classes
        class_names(
          "flex cursor-pointer list-none items-center rounded-xl [&::-webkit-details-marker]:hidden",
          compact ? "size-[54px] justify-center hover:bg-shell-active" : [
            "h-[54px] gap-3.5 border border-transparent pr-4 pl-[9px] text-ink hover:bg-shell-active",
            "group-open/user-menu:rounded-t-none group-open/user-menu:rounded-b-2xl group-open/user-menu:border-cream-line",
            "group-open/user-menu:bg-surface group-open/user-menu:hover:bg-field"
          ]
        )
      end

      def panel_classes
        class_names(
          "absolute z-40 grid gap-0.5 bg-surface p-2 border border-cream-line",
          compact ? "bottom-0 left-full ml-3 w-64 rounded-2xl" : "inset-x-0 bottom-full rounded-t-2xl border-b-0"
        )
      end
    end
  end
end
