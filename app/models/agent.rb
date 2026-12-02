class Agent < ApplicationRecord
  has_many :account_agents, dependent: :restrict_with_exception

  validates :name, presence: true, format: { with: /\A[a-z][a-z0-9]*(?:_[a-z0-9]+)*\z/ }, uniqueness: true

  validates :instructions, presence: true

  def self.display_name(name, fallback: name.humanize)
    I18n.t("agents.profiles.#{name}.name", default: fallback)
  end

  def display_name
    self.class.display_name(name)
  end

  def execution_profile
    { "name" => name, "instructions" => instructions }
  end
end
