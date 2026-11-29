module Organisms
  module SettingsNav
    class Component < ViewComponent::Base
      def initialize(user:, section:, provider_credential:)
        @user = user
        @section = section.to_s
        @provider_credential = provider_credential
      end

      private

      attr_reader :user, :section, :provider_credential

      def groups
        [
          [t("settings.nav.account"), [
            item(:profile, t("settings.nav.profile"), helpers.settings_path, :user),
            item(:access_tokens, t("placeholders.settings.access_tokens"), helpers.access_tokens_path, :key_round, trailing: :chevron),
            item(:model_keys, t("placeholders.settings.model_keys"), helpers.settings_section_path("model_keys"), :bot, trailing: :dot)
          ]],
          [t("settings.nav.preferences"), [
            item(:theme, t("placeholders.settings.theme"), helpers.settings_section_path("theme"), :sun_moon, trailing: :value, value: t("placeholders.settings.themes.#{user.theme}")),
            item(:language, t("locale_picker.label"), helpers.settings_section_path("language"), :globe, trailing: :value, value: t("locale_picker.languages.#{I18n.locale}"))
          ]]
        ]
      end

      def item(key, label, href, icon, trailing: nil, value: nil)
        { label: label, href: href, icon: icon, current: key.to_s == section, trailing: trailing, value: value }
      end

      def model_keys_dot_label
        return t("provider_credentials.status.none") unless provider_credential
        return if provider_credential.status_valid?

        t("provider_credentials.status.#{provider_credential.status}", provider: t("provider_credentials.providers.#{provider_credential.provider}"))
      end
    end
  end
end
