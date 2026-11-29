module Organisms
  module ProfileCard
    class Component < ViewComponent::Base
      def initialize(user:, owner:, private_view: false)
        @user = user
        @owner = owner
        @private_view = private_view
      end

      private

      attr_reader :user, :owner, :private_view
    end
  end
end
