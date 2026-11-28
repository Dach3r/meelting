module Organisms
  module ProfileCard
    class Component < ViewComponent::Base
      def initialize(user:, owner:)
        @user = user
        @owner = owner
      end

      private

      attr_reader :user, :owner
    end
  end
end
