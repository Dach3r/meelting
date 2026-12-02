class Agent < ApplicationRecord
  has_many :account_agents, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :slug, presence: true, format: { with: /\A[a-z][a-z0-9_-]*\z/ }, uniqueness: true

  def execution_profile
    instructions = Rails.root.join("config/agent_profiles", "#{slug}.md").read
    { "slug" => slug, "name" => name, "version" => Digest::SHA256.hexdigest(instructions), "instructions" => instructions }
  end
end
