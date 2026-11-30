module Molecules
  module EmptyState
    class Component < ViewComponent::Base
      def initialize(id:, icon:, title:, body:, action:, action_icon:, href:)
        @id = id
        @icon = icon
        @title = title
        @body = body
        @action = action
        @action_icon = action_icon
        @href = href
      end
    end
  end
end
