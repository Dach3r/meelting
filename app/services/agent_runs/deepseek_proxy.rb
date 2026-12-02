require "net/http"

module AgentRuns
  class DeepseekProxy
    ENDPOINT = URI("https://api.deepseek.com/chat/completions")
    MODEL = "deepseek-flash"
    MAX_BODY = 4.megabytes
    MAX_REQUESTS = 80

    def initialize(api_key, token)
      @api_key = api_key
      @token = token
      @requests = 0
    end

    def forward(message)
      unless ActiveSupport::SecurityUtils.secure_compare(message["token"].to_s, @token)
        return { status: 401 }
      end
      return { status: 429 } if @requests >= MAX_REQUESTS

      input = message["body"]
      return { status: 400 } unless input.is_a?(Hash) && input["messages"].is_a?(Array)
      return { status: 400 } unless Array(input["tools"]).all? { |tool| tool.is_a?(Hash) && tool["type"] == "function" }

      @requests += 1
      request = Net::HTTP::Post.new(ENDPOINT.request_uri)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request.body = input.merge("model" => MODEL, "max_tokens" => 8192, "thinking" => { "type" => "disabled" }).to_json

      body = +""
      Net::HTTP.new(ENDPOINT.host, ENDPOINT.port, nil).tap do |http|
        http.use_ssl = true
        http.open_timeout = 10
        http.read_timeout = 75
        http.write_timeout = 15
      end.start do |http|
        http.request(request) do |response|
          return { status: response.code.to_i } unless response.is_a?(Net::HTTPSuccess)

          response.read_body do |chunk|
            return { status: 502 } if body.bytesize + chunk.bytesize > MAX_BODY
            body << chunk
          end
          return { status: 502 } if body.include?(@api_key)

          return { status: 200, content_type: response.content_type, body: body.force_encoding("UTF-8").scrub }
        end
      end
    rescue IOError, SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError
      { status: 502 }
    end
  end
end
