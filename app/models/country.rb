class Country < ApplicationRecord
  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  def display_name
    I18n.t("countries.#{name.downcase}", default: name)
  end
end
