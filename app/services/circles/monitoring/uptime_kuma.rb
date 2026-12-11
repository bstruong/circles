# frozen_string_literal: true

require "net/http"
require "uri"

module Circles
  module Monitoring
    # Optional Uptime Kuma Push heartbeat for recurring Solid Queue jobs.
    # No-op when UPTIME_KUMA_PUSH_URL_JOBS is unset. Never raises.
    module UptimeKuma
      OPEN_TIMEOUT = 2
      READ_TIMEOUT = 3

      module_function

      def heartbeat_jobs!
        url = ENV["UPTIME_KUMA_PUSH_URL_JOBS"].presence
        return if url.blank?
        return true if Rails.env.test?

        uri = URI(url)
        Net::HTTP.start(
          uri.host,
          uri.port,
          use_ssl: uri.scheme == "https",
          open_timeout: OPEN_TIMEOUT,
          read_timeout: READ_TIMEOUT
        ) do |http|
          http.request(Net::HTTP::Get.new(uri))
        end
        true
      rescue StandardError => e
        Rails.logger.error("[Circles::Monitoring::UptimeKuma] push failed: #{e.message}")
        false
      end
    end
  end
end
