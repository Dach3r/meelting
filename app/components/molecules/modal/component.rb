module Molecules
  module Modal
    class Component < ViewComponent::Base
      def initialize(id:, title:, **html_options)
        @id = id
        @title = title
        @html_options = html_options
      end

      private

      attr_reader :id, :title, :html_options
    end
  end
end
