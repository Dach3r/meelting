module Molecules
  module ContributionGraph
    class Component < ViewComponent::Base
      DAY_LABELS = { 1 => :mon, 3 => :wed, 5 => :fri }.freeze
      LEVEL_CLASSES = %w[bg-surface bg-lime/30 bg-lime/55 bg-lime/80 bg-lime].freeze

      def initialize(calendar:)
        @calendar = calendar
      end

      private

      attr_reader :calendar

      def month_label(week)
        first = week.find { it.day == 1 }
        l(first, format: :month_abbr) if first
      end

      def tooltip_alignment(index)
        index < calendar.weeks.size / 2 ? "after:left-1/2 after:-translate-x-1/2" : "after:right-0"
      end

      def cell_title(date)
        t("users.contributions.tooltip", count: calendar.count(date), date: l(date, format: :day))
      end
    end
  end
end
