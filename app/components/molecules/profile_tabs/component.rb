module Molecules
  module ProfileTabs
    class Component < ViewComponent::Base
      Tab = Data.define(:key, :icon, :href, :count)

      def initialize(user:, current:, repositories_count:, show_stars: true)
        @user = user
        @current = current
        @repositories_count = repositories_count
        @show_stars = show_stars
      end

      private

      attr_reader :current

      def tabs
        tabs = [
          Tab.new(:overview, :book_open, helpers.user_path(@user.username), nil),
          Tab.new(:repositories, :folder_git_2, helpers.user_repositories_path(@user.username), @repositories_count)
        ]
        tabs << Tab.new(:stars, :star, helpers.user_stars_path(@user.username), nil) if @show_stars
        tabs
      end

      def tab_classes(tab)
        class_names(
          "flex h-10 items-center gap-2 rounded-full px-4 text-[15px] whitespace-nowrap transition-colors",
          tab.key == current ? "border border-line bg-field font-semibold text-ink" : "border border-transparent font-medium text-muted hover:bg-field hover:text-ink"
        )
      end
    end
  end
end
