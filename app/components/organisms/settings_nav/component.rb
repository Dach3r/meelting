module Organisms
  module SettingsNav
    class Component < ViewComponent::Base
      LABEL_KEYS = {
        "profile" => "settings.nav.profile",
        "access_tokens" => "placeholders.settings.access_tokens",
        "model_keys" => "placeholders.settings.model_keys",
        "preferences" => "settings.nav.preferences"
      }.freeze

      def initialize(section:)
        @section = section.to_s
      end

      def current_label_key
        LABEL_KEYS.fetch(section, "placeholders.settings.title")
      end

      private

      attr_reader :section

      def items
        [
          item("profile", helpers.settings_path, :user),
          item("access_tokens", helpers.access_tokens_path, :key_round),
          item("model_keys", helpers.provider_credentials_path, :bot),
          item("preferences", helpers.settings_section_path("preferences"), :sliders_horizontal)
        ]
      end

      def item(key, href, icon)
        { label: t(LABEL_KEYS.fetch(key)), href: href, icon: icon, current: key == section }
      end
    end
  end
end
