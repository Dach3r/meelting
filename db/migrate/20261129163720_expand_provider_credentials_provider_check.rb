class ExpandProviderCredentialsProviderCheck < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :provider_credentials, "provider IN ('deepseek')", name: "provider_credentials_provider_check"
    add_check_constraint :provider_credentials, "provider IN ('deepseek', 'anthropic', 'openai', 'gemini', 'grok', 'kimi')", name: "provider_credentials_provider_check"
  end
end
