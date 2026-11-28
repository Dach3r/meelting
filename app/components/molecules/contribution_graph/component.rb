module Molecules
  module ContributionGraph
    class Component < ViewComponent::Base
      WEEKS = 53
      DAY_LABELS = { 1 => :mon, 3 => :wed, 5 => :fri }.freeze

      def initialize(today: Date.current)
        @today = today
      end

      private

      attr_reader :today

      def weeks
        start = (today - (WEEKS - 1).weeks).beginning_of_week(:sunday)
        Array.new(WEEKS) { |week_| Array.new(7) { |day_| start + (week_ * 7) + day_ } }
      end

      def month_label(week)
        first = week.find { it.day == 1 }
        l(first, format: :month_abbr) if first
      end
    end
  end
end
