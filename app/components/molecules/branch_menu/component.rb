module Molecules
  module BranchMenu
    class Component < ViewComponent::Base
      def initialize(repository:, current:, branches:)
        @repository = repository
        @current = current
        @branches = branches
      end

      private

      attr_reader :repository, :current, :branches
    end
  end
end
