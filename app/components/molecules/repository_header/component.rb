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

      def visibility_icon
        repository.visibility_public? ? :globe : :lock
      end
    end
  end
end
