# frozen_string_literal: true

require "json"
require "cgi"

module Employment
  module Adapters
    class Greenhouse
      def initialize(board_token:, http: Http)
        @board_token = board_token
        @http = http
      end

      def fetch
        return failure("missing board_token") if @board_token.blank?

        url = "https://boards-api.greenhouse.io/v1/boards/#{CGI.escape(@board_token)}/jobs?content=true"
        response = @http.get(url)
        return failure(response[:error] || "HTTP error") unless response[:ok]

        payload = JSON.parse(response[:body])
        jobs = Array(payload["jobs"]).filter_map { |raw| normalize(raw) }
        { ok: true, jobs: jobs, error: nil }
      rescue JSON::ParserError
        failure("Invalid JSON from Greenhouse")
      end

      private

      def normalize(raw)
        id, title = raw["id"], raw["title"]
        return nil if id.blank? || title.blank?

        location = raw.dig("location", "name").to_s
        Employment::NormalizedJob.new(
          external_id: id.to_s,
          title: title,
          location: location.presence,
          remote: location.match?(/remote/i),
          url: raw["absolute_url"].presence,
          description: CGI.unescapeHTML(raw["content"].to_s).presence
        )
      end

      def failure(error) = { ok: false, jobs: [], error: error }
    end
  end
end
