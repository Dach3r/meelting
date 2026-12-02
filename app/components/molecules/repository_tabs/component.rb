module Molecules
  module RepositoryTabs
    class Component < ViewComponent::Base
      Tab = Data.define(:key, :icon)

      TABS = [
        Tab.new(:code, :code),
        Tab.new(:tasks, :circle_dot),
        Tab.new(:pull_requests, :git_pull_request),
        Tab.new(:agents, :bot),
        Tab.new(:actions, :circle_play)
      ].freeze
      SETTINGS = Tab.new(:settings, :settings)

      def initialize(repository:, current:)
        @repository = repository
        @current = current.to_sym
      end

      private

      attr_reader :current

      def href(tab)
        username = @repository.user.username
        return helpers.repository_path(username, @repository.slug) if tab.key == :code
        return helpers.repository_pull_requests_path(username, @repository.slug) if tab.key == :pull_requests
        return helpers.user_tasks_path(username, repository: @repository.slug) if tab.key == :tasks

        helpers.repository_section_path(username, @repository.slug, tab.key)
      end

      def link_classes(tab)
        class_names(
          "flex h-11 items-center gap-2 rounded-full px-[18px] text-[15px] whitespace-nowrap transition-colors focus-visible:ring-2 focus-visible:ring-ring",
          tab.key == current ? "bg-lime font-semibold text-on-lime" : "font-medium text-muted hover:bg-field hover:text-ink"
        )
      end
    end
  end
end
