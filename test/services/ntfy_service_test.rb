# frozen_string_literal: true

require "test_helper"

class NtfyServiceTest < ActiveSupport::TestCase
  class BoomJob < ApplicationJob
    def perform
      raise "boom"
    end
  end

  setup do
    Circles::Notifications::NtfyService.reset!
    ENV["NTFY_URL"] = "http://ntfy.test/watchtower-alerts"
    ENV["APP_HOST"] = "https://circles-mcp.example.ts.net"
  end

  teardown do
    Circles::Notifications::NtfyService.reset!
    ENV.delete("NTFY_URL")
    ENV.delete("NTFY_TOKEN")
    ENV.delete("APP_HOST")
  end

  test "failed job alert includes class, error, and /jobs link" do
    job = BoomJob.new
    job.job_id = "aj-test-1"
    error = RuntimeError.new("disk full")

    payload = Circles::Notifications::NtfyService.notify_failed_job!(job, error)

    assert_includes payload[:title], "BoomJob"
    assert_includes payload[:message], "disk full"
    assert_equal "https://circles-mcp.example.ts.net/jobs", payload[:actions].first[:url]
    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
  end

  test "failed job alert de-duplicates by job and error class" do
    job = BoomJob.new
    error = RuntimeError.new("once")

    Circles::Notifications::NtfyService.notify_failed_job!(job, error)
    assert_nil Circles::Notifications::NtfyService.notify_failed_job!(job, RuntimeError.new("again"))
    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
  end

  test "failed job alert is a no-op when NTFY_URL is unset" do
    ENV.delete("NTFY_URL")
    job = BoomJob.new

    assert_nil Circles::Notifications::NtfyService.notify_failed_job!(job, RuntimeError.new("offline"))
    assert_empty Circles::Notifications::NtfyService.sent_notifications
  end

  test "exception alert rate-limits by error class" do
    error = RuntimeError.new("unhandled")

    payload = Circles::Notifications::NtfyService.notify_exception!(error, context: { path: "/x" })
    assert_includes payload[:title], "RuntimeError"
    assert_includes payload[:message], "path=/x"

    assert_nil Circles::Notifications::NtfyService.notify_exception!(RuntimeError.new("again"))
    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
  end

  test "exception alert is a no-op when NTFY_URL is unset" do
    ENV.delete("NTFY_URL")

    assert_nil Circles::Notifications::NtfyService.notify_exception!(RuntimeError.new("offline"))
    assert_empty Circles::Notifications::NtfyService.sent_notifications
  end

  test "FORCE_SSL bare APP_HOST uses https scheme" do
    ENV["APP_HOST"] = "circles-mcp"
    ENV["CIRCLES_FORCE_SSL"] = "true"
    job = BoomJob.new
    job.job_id = "aj-ssl-1"
    payload = Circles::Notifications::NtfyService.notify_failed_job!(job, RuntimeError.new("x"))
    assert_equal "https://circles-mcp/jobs", payload[:actions].first[:url]
  ensure
    ENV.delete("CIRCLES_FORCE_SSL")
  end
end
