# frozen_string_literal: true

require "uri"

module Employment
  class AtsUrl
    HOSTS = {
      "jobs.ashbyhq.com" => "ashby",
      "jobs.gem.com" => "gem",
      "boards.greenhouse.io" => "greenhouse",
      "jobs.lever.co" => "lever"
    }.freeze

    Result = Data.define(:ok?, :url, :provider, :error)

    def self.parse(raw)
      new(raw).parse
    end

    def initialize(raw)
      @raw = raw.to_s.strip
    end

    def parse
      return fail("URL required") if @raw.blank?

      uri = URI.parse(@raw)
      return fail("must be http(s)") unless uri.is_a?(URI::HTTP) && uri.host.present?

      provider = HOSTS[uri.host.downcase]
      return fail("unsupported ATS host (use Ashby, Gem, Greenhouse, or Lever)") unless provider

      uri.fragment = nil
      # Match hydrate.mjs canonical (strip trailing slash).
      url = uri.to_s.sub(%r{/\z}, "")
      Result.new(ok?: true, url: url, provider: provider, error: nil)
    rescue URI::InvalidURIError
      fail("invalid URL")
    end

    private

    def fail(error) = Result.new(ok?: false, url: nil, provider: nil, error: error)
  end
end
