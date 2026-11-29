class Country < ApplicationRecord
  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :phone_code, presence: true

  def display_name
    I18n.t("countries.#{name.downcase}", default: name)
  end
end
