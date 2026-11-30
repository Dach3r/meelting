module Organisms
  module SettingsNav
    class Component < ViewComponent::Base
      SECTIONS = {
        "profile" => { label_key: "settings.nav.profile", icon: :user }.freeze,
        "access_tokens" => { label_key: "placeholders.settings.access_tokens", icon: :key_round }.freeze,
        "ssh_keys" => { label_key: "ssh_keys.index.title", icon: :key_round }.freeze,
        "model_keys" => { label_key: "placeholders.settings.model_keys", icon: :bot }.freeze,
        "preferences" => { label_key: "settings.nav.preferences", icon: :sliders_horizontal }.freeze
      }.freeze
      DEFAULT_SECTION = { label_key: "placeholders.settings.title", icon: :settings_2 }.freeze

      def initialize(section:)
        @section = section.to_s
      end

      def current_section
        SECTIONS.fetch(section, DEFAULT_SECTION)
      end

      private

      attr_reader :section

      def items
        [
          item("profile", helpers.settings_path),
          item("access_tokens", helpers.access_tokens_path),
          item("ssh_keys", helpers.ssh_keys_path),
          item("model_keys", helpers.provider_credentials_path),
          item("preferences", helpers.settings_section_path("preferences"))
        ]
      end

      def item(key, href)
        details = SECTIONS.fetch(key)
        { label: t(details[:label_key]), href: href, icon: details[:icon], current: key == section }
      end
    end
  end
end
