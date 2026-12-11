# frozen_string_literal: true

require "net/http"
require "uri"

module Employment
  module Adapters
    module Http
      module_function

      def get(url, open_timeout: 5, read_timeout: 15)
        uri = URI(url)
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
          open_timeout: open_timeout, read_timeout: read_timeout) do |http|
          http.request(Net::HTTP::Get.new(uri))
        end
        {
          ok: response.is_a?(Net::HTTPSuccess),
          body: response.body.to_s,
          content_type: response["content-type"].to_s,
          error: response.is_a?(Net::HTTPSuccess) ? nil : "HTTP #{response.code}"
        }
      rescue StandardError => e
        { ok: false, body: "", content_type: "", error: e.message }
      end
    end
  end
end
