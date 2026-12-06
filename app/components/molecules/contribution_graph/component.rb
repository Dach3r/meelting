module Molecules
  module ContributionGraph
    class Component < ViewComponent::Base
      DAY_LABELS = %i[sun mon tue wed thu fri sat].freeze
      LEVEL_CLASSES = %w[bg-surface bg-lime/30 bg-lime/55 bg-lime/80 bg-lime].freeze

      def initialize(calendar:, profile:, selected_date: nil)
        @calendar = calendar
        @profile = profile
        @selected_date = selected_date
      end

      private

      attr_reader :calendar, :profile, :selected_date

      def day_path(date)
        helpers.user_path(profile.username, date: date.iso8601, anchor: "contributions")
      end

      def selected_classes(date)
        date == selected_date ? "outline outline-2 outline-offset-2 outline-lime-deep dark:outline-lime" : ""
      end

      def month_label(week)
        first = week.find { it.day == 1 }
        l(first, format: :month_abbr) if first
      end

      def tooltip_alignment(index)
        index < calendar.weeks.size / 2 ? "after:left-1/2 after:-translate-x-1/2" : "after:right-0"
      end

      def month_gap(index, week)
        index.positive? && month_label(week) ? "ml-1.5" : ""
      end

      def cell_title(date)
        t("users.contributions.tooltip", count: calendar.count(date), date: l(date, format: :day))
      end
    end
  end
end
