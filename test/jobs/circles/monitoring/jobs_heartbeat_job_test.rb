# frozen_string_literal: true

require "test_helper"

class Circles::Monitoring::JobsHeartbeatJobTest < ActiveSupport::TestCase
  teardown do
    ENV.delete("UPTIME_KUMA_PUSH_URL_JOBS")
  end

  test "perform heartbeats when push URL is set" do
    ENV["UPTIME_KUMA_PUSH_URL_JOBS"] = "http://kuma.test/api/push/secret"
    assert_equal true, Circles::Monitoring::JobsHeartbeatJob.perform_now
  end

  test "perform is a no-op when push URL is unset" do
    ENV.delete("UPTIME_KUMA_PUSH_URL_JOBS")
    assert_nil Circles::Monitoring::JobsHeartbeatJob.perform_now
  end
end
