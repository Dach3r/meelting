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
          "-mb-px flex h-12 items-center gap-2 whitespace-nowrap border-b-2 text-[15px] transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring",
          tab.key == current ? "border-lime-deep font-semibold text-ink dark:border-lime" : "border-transparent font-medium text-muted hover:border-line hover:text-ink"
        )
      end
    end
  end
end
