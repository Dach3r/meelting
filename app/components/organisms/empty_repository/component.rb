module Organisms
  module EmptyRepository
    class Component < ViewComponent::Base
      def initialize(repository:)
        @repository = repository
      end

      private

      attr_reader :repository

      def username
        repository.user.username
      end

      def branch
        repository.default_branch
      end
    end
  end
end
