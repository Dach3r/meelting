class ProviderCredential < ApplicationRecord
  belongs_to :user

  encrypts :api_key

  enum :provider, %w[deepseek anthropic openai gemini grok kimi].index_with(&:itself), default: :deepseek, validate: true
  enum :status, { unverified: "unverified", valid: "valid", invalid: "invalid" }, default: :unverified, prefix: true

  normalizes :api_key, with: ->(api_key_) { api_key_.strip }

  validates :api_key, presence: true, format: { with: /\A[!-~]+\z/, allow_blank: true }
  validates :provider, uniqueness: { scope: :user_id }

  def record_verification(status, error: nil)
    self.status = status
    self.validated_at = Time.current
    self.last_error = error
  end
end
