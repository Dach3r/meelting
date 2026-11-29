module Molecules
  module CommitSubject
    # A commit subject with its Conventional Commits type set apart and any gitmoji dropped.
    class Component < ViewComponent::Base
      def initialize(commit:, **html_options)
        @commit = commit
        @html_options = html_options
      end

      def call
        type, description = @commit.subject_parts
        tag.span(**@html_options) do
          safe_join([(tag.span(type, class: "font-mono text-[12.5px] text-forest-muted") if type), description].compact, " ")
        end
      end
    end
  end
end
