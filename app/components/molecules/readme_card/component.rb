module Molecules
  module ReadmeCard
    class Component < ViewComponent::Base
      def initialize(readme:)
        @readme = readme
      end

      private

      attr_reader :readme
    end
  end
end
