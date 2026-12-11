# frozen_string_literal: true

module Circles
  module Monitoring
    # Pings Uptime Kuma so the "circles jobs" push monitor stays green while
    # Solid Queue's recurring scheduler + workers are alive.
    class JobsHeartbeatJob < ApplicationJob
      queue_as :default

      def perform
        Circles::Monitoring::UptimeKuma.heartbeat_jobs!
      end
    end
  end
end
