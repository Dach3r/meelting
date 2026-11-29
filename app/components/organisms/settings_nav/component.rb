module Organisms
  module SettingsNav
    class Component < ViewComponent::Base
      def initialize(section:)
        @section = section.to_s
      end

      private

      attr_reader :section

      def items
        [
          item(:profile, t("settings.nav.profile"), helpers.settings_path, :user),
          item(:access_tokens, t("placeholders.settings.access_tokens"), helpers.access_tokens_path, :key_round),
          item(:model_keys, t("placeholders.settings.model_keys"), helpers.settings_section_path("model_keys"), :bot),
          item(:preferences, t("settings.nav.preferences"), helpers.settings_section_path("preferences"), :sliders_horizontal)
        ]
      end

      def item(key, label, href, icon)
        { label: label, href: href, icon: icon, current: key.to_s == section }
      end
    end
  end
end
