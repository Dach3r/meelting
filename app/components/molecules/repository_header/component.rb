module Molecules
  module RepositoryHeader
    class Component < ViewComponent::Base
      def initialize(repository:, clone_menu: nil)
        @repository = repository
        @clone_menu = clone_menu || Molecules::CloneMenu::Component.new(repository: repository)
      end

      private

      attr_reader :repository, :clone_menu

      def username
        repository.user.username
      end

      def initial
        repository.name.first.downcase
      end
    end
  end
end
