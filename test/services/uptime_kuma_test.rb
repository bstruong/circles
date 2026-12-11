# frozen_string_literal: true

require "test_helper"

class UptimeKumaTest < ActiveSupport::TestCase
  teardown do
    ENV.delete("UPTIME_KUMA_PUSH_URL_JOBS")
  end

  test "heartbeat is a no-op when push URL is unset" do
    ENV.delete("UPTIME_KUMA_PUSH_URL_JOBS")
    assert_nil Circles::Monitoring::UptimeKuma.heartbeat_jobs!
  end

  test "heartbeat returns true in test when push URL is set" do
    ENV["UPTIME_KUMA_PUSH_URL_JOBS"] = "http://kuma.test/api/push/secret"
    assert_equal true, Circles::Monitoring::UptimeKuma.heartbeat_jobs!
  end
end
