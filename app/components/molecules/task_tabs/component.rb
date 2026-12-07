module Molecules
  module TaskTabs
    class Component < ViewComponent::Base
      Tab = Data.define(:key, :icon, :href)

      def initialize(owner:, task:, current:, manage: false)
        @owner = owner
        @task = task
        @current = current.to_sym
        @manage = manage
      end

      def render?
        @owner.present? && @task.present?
      end

      private

      attr_reader :current

      def tabs
        all = [
          Tab.new(:details, :circle_dot, helpers.user_task_path(@owner.username, @task)),
          Tab.new(:conversations, :message_circle, helpers.user_task_conversations_path(@owner.username, @task)),
          Tab.new(:agents, :bot, helpers.user_task_agents_path(@owner.username, @task)),
          Tab.new(:runs, :circle_play, helpers.user_task_runs_path(@owner.username, @task))
        ]
        @manage ? all : all.first(2)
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
