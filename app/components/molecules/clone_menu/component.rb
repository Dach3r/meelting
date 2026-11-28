module Molecules
  module CloneMenu
    class Component < ViewComponent::Base
      def initialize(repository:)
        @repository = repository
      end

      private

      attr_reader :repository
    end
  end
end
