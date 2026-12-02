class Agent < ApplicationRecord
  has_many :account_agents, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :slug, presence: true, format: { with: /\A[a-z][a-z0-9_-]*\z/ }, uniqueness: true

  def instructions
    Rails.root.join("config/agent_profiles", "#{slug}.md").read
  end

  def execution_profile
    content = instructions
    { "slug" => slug, "name" => name, "version" => Digest::SHA256.hexdigest(content), "instructions" => content }
  end
end
