module Organisms
  module ProfileCard
    class Component < ViewComponent::Base
      def initialize(user:, owner:, counts:)
        @user = user
        @owner = owner
        @counts = counts
      end

      private

      attr_reader :user, :owner, :counts

      def total_count
        counts.values.sum
      end

      def public_count
        counts.fetch("public", 0)
      end
    end
  end
end
