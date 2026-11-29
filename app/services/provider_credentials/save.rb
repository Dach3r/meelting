require "json"
require "net/http"

module ProviderCredentials
  # Verifies the key with a cheap provider call before saving it. A rejected key is not
  # saved; a timeout or network error saves it as unverified.
  class Save
    ENDPOINTS = {
      "deepseek" => URI("https://api.deepseek.com/models"),
      "anthropic" => URI("https://api.anthropic.com/v1/models"),
      "openai" => URI("https://api.openai.com/v1/models"),
      "gemini" => URI("https://generativelanguage.googleapis.com/v1beta/models"),
      "grok" => URI("https://api.x.ai/v1/models"),
      "kimi" => URI("https://api.moonshot.ai/v1/models")
    }.freeze
    OPEN_TIMEOUT = 3
    READ_TIMEOUT = 5
    NETWORK_ERRORS = [Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, EOFError].freeze

    def self.call(credential, request: method(:list_models))
      new(credential, request).call
    end

    def self.list_models(provider, api_key)
      uri = ENDPOINTS.fetch(provider)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http_|
        http_.max_retries = 0
        response = http_.get(uri.request_uri, headers(provider, api_key))
        code = response.code.to_i
        provider == "gemini" && code == 400 && gemini_key_rejected?(response.body) ? 401 : code
      end
    end

    def self.headers(provider, api_key)
      authentication = case provider
      when "anthropic" then { "x-api-key" => api_key, "anthropic-version" => "2023-06-01" }
      when "gemini" then { "x-goog-api-key" => api_key }
      else { "Authorization" => "Bearer #{api_key}" }
      end

      authentication.merge("Accept" => "application/json")
    end

    def self.gemini_key_rejected?(body)
      case JSON.parse(body.to_s, symbolize_names: true)
      in { "error": { "details": [*, { "reason": "API_KEY_INVALID" }, *] } }
        true
      else
        false
      end
    rescue JSON::ParserError
      false
    end

    private_class_method :headers, :gemini_key_rejected?

    def initialize(credential, request)
      @credential = credential
      @request = request
    end

    def call
      return false unless credential.valid?

      verify
      return reject if credential.status_invalid?

      credential.save
    end

    private

    attr_reader :credential, :request

    def verify
      code = request.call(credential.provider, credential.api_key)
      case code
      when 200 then credential.record_verification(:valid)
      when 401, 403 then credential.record_verification(:invalid, error: "http_#{code}")
      else credential.record_verification(:unverified, error: "http_#{code}")
      end
    rescue *NETWORK_ERRORS => error
      credential.record_verification(:unverified, error: error.is_a?(Timeout::Error) ? "timeout" : "network")
    end

    def reject
      credential.errors.add(:api_key, :rejected)
      false
    end
  end
end
