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
      REPOSITORY_SECTIONS = {
        "settings" => { label_key: "settings.nav.general", icon: :settings_2 }.freeze,
        "labels" => { label_key: "tasks.fields.labels", icon: :tag }.freeze
      }.freeze
      DEFAULT_SECTION = { label_key: "placeholders.settings.title", icon: :settings_2 }.freeze

      def initialize(section:, repository: nil)
        @section = section.to_s
        @repository = repository
      end

      def current_section
        sections.fetch(section, DEFAULT_SECTION)
      end

      private

      attr_reader :section

      def items
        if @repository
          username = @repository.user.username
          slug = @repository.slug
          items = [item("settings", helpers.repository_section_path(username, slug, "settings"))]
          items << item("labels", helpers.repository_labels_path(username, slug)) if helpers.repository_owner?
          return items
        end

        [
          item("profile", helpers.settings_path),
          item("access_tokens", helpers.access_tokens_path),
          item("ssh_keys", helpers.ssh_keys_path),
          item("model_keys", helpers.provider_credentials_path),
          item("preferences", helpers.settings_section_path("preferences"))
        ]
      end

      def item(key, href)
        details = sections.fetch(key)
        { label: t(details[:label_key]), href: href, icon: details[:icon], current: key == section }
      end

      def sections
        @repository ? REPOSITORY_SECTIONS : SECTIONS
      end
    end
  end
end
