module Molecules
  module RepositoryHeader
    class Component < ViewComponent::Base
      def initialize(repository:, clone_menu: nil, owner: false)
        @repository = repository
        @owner = owner
        @clone_menu = clone_menu || Molecules::CloneMenu::Component.new(repository: repository, owner: owner)
      end

      private

      attr_reader :repository, :clone_menu, :owner

      def username
        repository.user.username
      end

      def visibility_icon
        repository.visibility_public? ? :globe : :lock
      end
    end
  end
end
