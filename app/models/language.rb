class Language < ApplicationRecord
  NAMES_BY_LOCALE = { "en" => "english", "es" => "spanish" }.freeze

  def self.for_locale(locale)
    name = NAMES_BY_LOCALE[locale.to_s]
    find_by(name: name, active: true) if name.present?
  end

  def locale
    NAMES_BY_LOCALE.key(name) if active?
  end
end
