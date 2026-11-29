module Atoms
  module CopyButton
    # Icon button that copies a piece of text and confirms with a check.
    class Component < ViewComponent::Base
      def initialize(text:, label:, copied:, **html_options)
        @text = text
        @label = label
        @copied = copied
        @html_options = html_options
      end

      private

      attr_reader :text, :label, :copied, :html_options
    end
  end
end
