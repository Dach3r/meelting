module Molecules
  module ProfileTabs
    class Component < ViewComponent::Base
      Tab = Data.define(:key, :icon, :href, :count)

      def initialize(user:, current:, repositories_count:)
        @user = user
        @current = current
        @repositories_count = repositories_count
      end

      private

      attr_reader :current

      def tabs
        [
          Tab.new(:overview, :book_open, helpers.user_path(@user.username), nil),
          Tab.new(:repositories, :folder_git_2, helpers.user_repositories_path(@user.username), @repositories_count),
          Tab.new(:stars, :star, helpers.user_stars_path(@user.username), nil)
        ]
      end

      def tab_classes(tab)
        class_names(
          "-mb-px flex h-12 items-center gap-2 border-b-2 px-3.5 text-[15px] whitespace-nowrap",
          tab.key == current ? "border-lime-deep font-semibold text-ink dark:border-lime" : "border-transparent font-medium text-muted hover:text-ink"
        )
      end
    end
  end
end
