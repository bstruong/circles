# frozen_string_literal: true

require "test_helper"

class ApplicationJobAlertTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  class DiscardedJob < ApplicationJob
    discard_on RuntimeError

    def perform
      raise RuntimeError, "forced failure"
    end
  end

  class BareRaiseJob < ApplicationJob
    def perform
      raise RuntimeError, "bare boom"
    end
  end

  setup do
    Circles::Notifications::NtfyService.reset!
    ENV["NTFY_URL"] = "http://ntfy.test/watchtower-alerts"
  end

  teardown do
    Circles::Notifications::NtfyService.reset!
    ENV.delete("NTFY_URL")
  end

  test "after_discard alerts ntfy once when a job is discarded" do
    DiscardedJob.perform_now

    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
    assert_includes Circles::Notifications::NtfyService.sent_notifications.first[:title], "DiscardedJob"
  end

  test "around_perform alerts ntfy once when a job raises" do
    assert_raises(RuntimeError) { BareRaiseJob.perform_now }

    assert_equal 1, Circles::Notifications::NtfyService.sent_notifications.size
    assert_includes Circles::Notifications::NtfyService.sent_notifications.first[:title], "BareRaiseJob"
  end
end
