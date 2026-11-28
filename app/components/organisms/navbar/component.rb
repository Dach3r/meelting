module Organisms
  module Navbar
    class Component < ViewComponent::Base
      def initialize(authenticated:, shell: authenticated)
        @authenticated = authenticated
        @shell = shell
      end

      private

      attr_reader :authenticated, :shell
    end
  end
end
