module Molecules
  module Modal
    class Component < ViewComponent::Base
      def initialize(id:, title:, headless: false, **html_options)
        @id = id
        @title = title
        @headless = headless
        @html_options = html_options
      end

      private

      attr_reader :id, :title, :headless, :html_options
    end
  end
end
