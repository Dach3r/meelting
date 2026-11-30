module Organisms
  module ScopePicker
    class Component < ViewComponent::Base
      ICONS = { "git" => "git-branch", "api" => "braces" }.freeze

      def initialize(access_token:, field_name: "access_token[scopes][]")
        @access_token = access_token
        @field_name = field_name
      end

      private

      attr_reader :access_token, :field_name

      def groups
        AccessToken::SCOPE_GROUPS.map do |key, scopes|
          { key: key, scopes: scopes, icon: ICONS.fetch(key, "key-round"), selected: (scopes & access_token.scopes).size }
        end
      end

      def checked?(scope)
        access_token.scopes.include?(scope)
      end

      def tab_id(key)
        "scope_picker_tab_#{key}"
      end

      def panel_id(key)
        "scope_picker_panel_#{key}"
      end

      def scope_id(scope)
        "access_token_scopes_#{scope}"
      end
    end
  end
end
