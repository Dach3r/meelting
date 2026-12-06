module Molecules
  module ContributionActivity
    class Component < ViewComponent::Base
      def initialize(calendar:, date:)
        @calendar = calendar
        @date = date
      end

      private

      attr_reader :calendar, :date

      def activity
        @activity ||= calendar.activity_on(date)
      end

      def commits
        activity[:commits]
      end

      def tasks
        activity[:tasks]
      end

      def pull_requests
        activity[:pull_requests]
      end

      def empty?
        commits.empty? && tasks.empty? && pull_requests.empty?
      end

      def commit_total
        commits.values.sum
      end
    end
  end
end
