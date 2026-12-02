class Agent < ApplicationRecord
  has_many :account_agents, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :slug, presence: true, format: { with: /\A[a-z][a-z0-9_-]*\z/ }, uniqueness: true

  validates :instructions, presence: true

  def execution_profile
    { "slug" => slug, "name" => name, "instructions" => instructions }
  end
end
