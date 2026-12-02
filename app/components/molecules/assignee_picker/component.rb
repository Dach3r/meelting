module Molecules
  module AssigneePicker
    # Radio list of who can take a task; the chosen row expands to show that assignee's task counts by status.
    class Component < ViewComponent::Base
      Option = Struct.new(:value, :assignee, :name, :detail, :kind, :disabled, keyword_init: true)

      def initialize(user:, agents:, selected: nil, counts: {}, agents_enabled: true)
        @user = user
        @agents = agents
        @selected = selected.to_s
        @counts = counts
        @agents_enabled = agents_enabled
      end

      private

      def options
        [
          Option.new(value: "", assignee: nil, name: t("tasks.unassigned")),
          Option.new(value: "User:#{@user.id}", assignee: @user, name: @user.full_name, detail: @user.email_address, kind: :user),
          *@agents.map { |agent| Option.new(value: "Agent:#{agent.id}", assignee: agent, name: agent.name, detail: t("tasks.assignee_picker.agent"), disabled: !@agents_enabled) }
        ]
      end

      def checked?(option)
        option.value == @selected
      end

      def count_for(option, status)
        @counts[[option.assignee.class.name, option.assignee.id, status]].to_i
      end

      def search_text(option)
        [option.name, option.detail].compact.join(" ").downcase
      end
    end
  end
end
