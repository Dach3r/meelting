module Molecules
  module ExpiryPicker
    class Component < ViewComponent::Base
      PRESETS = [7, 30, 90, 365].freeze

      def initialize(form:, attribute:, label:)
        @form = form
        @attribute = attribute
        @label = label
      end

      private

      attr_reader :form, :attribute, :label

      def value
        form.object.public_send(attribute)
      end

      def never_selected?
        value.blank?
      end

      def hint
        value.present? ? t("access_tokens.expiry.expires_on", date: l(value.to_date, format: :long)) : t("access_tokens.expiry.never_hint")
      end

      def preset_label(days)
        days == 365 ? t("access_tokens.expiry.one_year") : t("access_tokens.expiry.days", count: days)
      end
    end
  end
end
