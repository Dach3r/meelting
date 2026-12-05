module Molecules
  module UserMenu
    class Component < ViewComponent::Base
      ROW_CLASSES = "flex h-11 w-full cursor-pointer items-center gap-3 rounded-xl px-3 text-left text-sm font-medium".freeze
      ITEM_CLASSES = "#{ROW_CLASSES} text-ink hover:bg-field".freeze
      MUTED_ITEM_CLASSES = "#{ROW_CLASSES} text-forest-muted hover:bg-field hover:text-ink".freeze
      SIGN_OUT_CLASSES = "#{ROW_CLASSES} text-danger hover:bg-danger-soft".freeze
      CARD_CLASSES = "flex h-[54px] w-full items-center gap-3.5 rounded-2xl border border-cream-line pr-4 pl-[9px] text-ink hover:bg-shell-active".freeze

      def initialize(user:, compact: false)
        @user = user
        @compact = compact
      end

      private

      attr_reader :user, :compact

      def initial
        user.initials.first
      end
    end
  end
end
