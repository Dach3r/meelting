module Molecules
  module UserMenu
    class Component < ViewComponent::Base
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

      def details_classes
        class_names("group/user-menu relative", compact ? nil : "rounded-2xl")
      end

      def summary_classes
        class_names(
          "flex cursor-pointer list-none items-center [&::-webkit-details-marker]:hidden",
          compact ? "size-[54px] justify-center rounded-xl hover:bg-shell-active" : [
            "h-[54px] gap-3.5 rounded-2xl border border-cream-line pr-4 pl-[9px] text-ink hover:bg-shell-active",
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
