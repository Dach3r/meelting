module Molecules
  module EmptyState
    class Component < ViewComponent::Base
      def initialize(id:, icon:, title:, body:, action: nil, action_icon: nil, href: nil)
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
