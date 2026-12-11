# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Circles
  module Notifications
    # Thin ntfy client for Circles ops alerts. No-op when NTFY_URL is unset.
    # Never raises; short timeouts so alerting cannot block job or request paths.
    class NtfyService
      OPEN_TIMEOUT = 2
      READ_TIMEOUT = 3
      FAILED_JOB_DEDUP_TTL = 1.hour
      EXCEPTION_RATE_LIMIT_TTL = 15.minutes

      class << self
        attr_accessor :sent_notifications

        def reset!
          @sent_notifications = []
          @process_stamps = {}
        end

        def notify_failed_job!(job, error)
          @sent_notifications ||= []
          ntfy_url = ENV["NTFY_URL"].presence
          return if ntfy_url.blank?

          job_class = job.class.name
          error_class = error.class.name
          dedup_key = "circles:ntfy:failed_job:#{job_class}:#{error_class}"
          return if recently_notified?(dedup_key)

          payload = {
            topic: topic_from(ntfy_url),
            title: "Circles job failed: #{job_class}",
            message: "#{error_class}: #{error.message.to_s.truncate(280)}\nJob id: #{job.job_id}",
            priority: 4,
            tags: [ "warning", "jobs" ],
            actions: [ { action: "view", label: "Open Mission Control", url: jobs_url } ]
          }

          @sent_notifications << payload
          mark_notified!(dedup_key, FAILED_JOB_DEDUP_TTL) if dispatch!(ntfy_url, payload)
          payload
        end

        def notify_exception!(error, context: {})
          @sent_notifications ||= []
          ntfy_url = ENV["NTFY_URL"].presence
          return if ntfy_url.blank?

          error_class = error.class.name
          rate_key = "circles:ntfy:exception:#{error_class}"
          return if recently_notified?(rate_key)

          context_bits = context.to_h.map { |k, v| "#{k}=#{v}" }.join(" ")
          payload = {
            topic: topic_from(ntfy_url),
            title: "Circles exception: #{error_class}",
            message: [
              error.message.to_s.truncate(280),
              context_bits.presence
            ].compact.join("\n"),
            priority: 4,
            tags: [ "rotating_light", "exception" ],
            actions: [ { action: "view", label: "Open Circles", url: app_host } ]
          }

          @sent_notifications << payload
          mark_notified!(rate_key, EXCEPTION_RATE_LIMIT_TTL) if dispatch!(ntfy_url, payload)
          payload
        end

        private

        def topic_from(ntfy_url)
          ntfy_url.to_s.split("/").last.presence || "watchtower-alerts"
        end

        def app_host
          ENV.fetch("APP_HOST", "http://127.0.0.1:3000").then do |host|
            next host if host.start_with?("http://", "https://")
            scheme = ENV["CIRCLES_FORCE_SSL"] == "true" ? "https" : "http"
            "#{scheme}://#{host}"
          end
        end

        def jobs_url
          "#{app_host.chomp("/")}/jobs"
        end

        def recently_notified?(key)
          # null_store (tests) cannot persist TTL keys — use a process stamp there only.
          if Rails.env.test?
            process_stamps[key]
          else
            Rails.cache.read(key).present?
          end
        end

        def mark_notified!(key, ttl)
          process_stamps[key] = true
          Rails.cache.write(key, Time.current.iso8601, expires_in: ttl) unless Rails.env.test?
        end

        def process_stamps
          @process_stamps ||= {}
        end

        # Returns true when the notification was accepted (or skipped in test).
        def dispatch!(ntfy_url, payload)
          return true if Rails.env.test?
          return false if ntfy_url.blank?

          uri = URI(ntfy_url)
          headers = { "Content-Type" => "application/json" }
          token = ENV["NTFY_TOKEN"].presence
          headers["Authorization"] = "Bearer #{token}" if token

          response = Net::HTTP.start(
            uri.host,
            uri.port,
            use_ssl: uri.scheme == "https",
            open_timeout: OPEN_TIMEOUT,
            read_timeout: READ_TIMEOUT
          ) do |http|
            req = Net::HTTP::Post.new(uri)
            headers.each { |k, v| req[k] = v }
            req.body = payload.to_json
            http.request(req)
          end

          return true if response.is_a?(Net::HTTPSuccess)

          Rails.logger.error("[Circles::NtfyService] ntfy HTTP #{response.code}")
          false
        rescue StandardError => e
          Rails.logger.error("[Circles::NtfyService] Failed to dispatch push notification: #{e.message}")
          false
        end
      end
    end
  end
end
