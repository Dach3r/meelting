module Atoms
  module PriorityBars
    class Component < ViewComponent::Base
      LEVELS = { "low" => 1, "medium" => 2, "high" => 3, "urgent" => 4 }.freeze
      FILLS = { "low" => "bg-muted", "medium" => "bg-muted", "high" => "bg-warn", "urgent" => "bg-danger" }.freeze
      HEIGHTS = %w[h-[5px] h-2 h-[11px] h-3.5].freeze

      def initialize(priority:, **html_options)
        @priority = priority.to_s
        @html_options = html_options
        raise KeyError, "unknown priority: #{@priority}" unless LEVELS.key?(@priority)
      end

      def call
        tag.span safe_join(HEIGHTS.each_with_index.map { |height_, index_| tag.i(class: class_names("w-[3px] rounded-[1px]", height_, index_ < LEVELS.fetch(@priority) ? FILLS.fetch(@priority) : "bg-chip")) }),
                 **@html_options.except(:class), class: class_names("inline-flex h-3.5 items-end gap-0.5", @html_options[:class]), "aria-hidden": true
      end
    end
  end
end
