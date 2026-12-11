# frozen_string_literal: true

require "test_helper"

class ErrorSubscriberTest < ActiveSupport::TestCase
  setup do
    Circles::Notifications::NtfyService.reset!
    ENV["NTFY_URL"] = "http://ntfy.test/watchtower-alerts"
  end

  teardown do
    Circles::Notifications::NtfyService.reset!
    ENV.delete("NTFY_URL")
  end

  test "unhandled Rails.error report notifies ntfy" do
    Rails.error.report(RuntimeError.new("subscriber boom"), handled: false, severity: :error)

    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
    assert_includes Circles::Notifications::NtfyService.sent_notifications.first[:title], "RuntimeError"
  end

  test "handled errors do not notify" do
    Rails.error.report(RuntimeError.new("handled"), handled: true)
    assert_empty Circles::Notifications::NtfyService.sent_notifications
  end
end
