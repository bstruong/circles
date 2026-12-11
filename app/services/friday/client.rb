# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Friday
  # OpenAI-compatible /v1 chat on AM5+RTX 3060. Fails loudly if unset/unreachable.
  class Client
    Error = Class.new(StandardError)

    def initialize(base_url: ENV["OPENAI_BASE_URL"], model: ENV.fetch("FRIDAY_MODEL", "local"))
      @base_url = base_url.to_s.strip
      @model = model
      raise Error, "OPENAI_BASE_URL is not set (FRIDAY requires AM5 + RTX 3060 inference)" if @base_url.empty?
    end

    def chat(messages)
      # OPENAI_BASE_URL is expected to end at /v1 (see .env.example).
      base = @base_url.chomp("/")
      uri = URI.parse("#{base}/chat/completions")
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = 5
      http.read_timeout = 60
      req = Net::HTTP::Post.new(uri)
      req["Content-Type"] = "application/json"
      req.body = { model: @model, messages: messages }.to_json
      res = http.request(req)
      raise Error, "FRIDAY inference error: HTTP #{res.code} #{res.body.to_s.truncate(200)}" unless res.is_a?(Net::HTTPSuccess)

      JSON.parse(res.body).dig("choices", 0, "message", "content").to_s
    rescue Error
      raise
    rescue StandardError => e
      raise Error, "FRIDAY inference unreachable: #{e.message}"
    end
  end
end
