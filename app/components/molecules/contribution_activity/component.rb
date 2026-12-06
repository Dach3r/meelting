module Molecules
  module ContributionActivity
    class Component < ViewComponent::Base
      def initialize(calendar:, date:, profile:)
        @calendar = calendar
        @date = date
        @profile = profile
      end

      private

      attr_reader :calendar, :date, :profile

      def close_path
        helpers.user_path(profile.username, anchor: "contributions")
      end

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
