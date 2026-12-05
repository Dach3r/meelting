module Molecules
  module UserMenu
    class Component < ViewComponent::Base
      ROW_CLASSES = "flex h-11 w-full cursor-pointer items-center gap-3 rounded-xl px-3 text-left text-sm font-medium".freeze
      ITEM_CLASSES = "#{ROW_CLASSES} text-ink hover:bg-field".freeze
      SIGN_OUT_CLASSES = "#{ROW_CLASSES} text-danger hover:bg-danger-soft".freeze
      SIGN_OUT_ROW_CLASSES = "flex h-10 w-full cursor-pointer items-center gap-2.5 rounded-xl px-3 text-left text-sm font-medium text-danger hover:bg-danger-soft".freeze
      PROFILE_CLASSES = "flex min-w-0 flex-1 items-center gap-3 rounded-2xl p-1.5 text-ink hover:bg-shell-active".freeze
      GEAR_CLASSES = "flex size-10 shrink-0 items-center justify-center rounded-xl text-forest-muted hover:bg-shell-active hover:text-ink".freeze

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
