# frozen_string_literal: true

require "test_helper"

class Employment::AtsAssistTest < ActiveSupport::TestCase
  test "requires source_url and defaults status to pending" do
    assist = Employment::AtsAssist.new
    assert_not assist.valid?
    assert_includes assist.errors[:source_url], "can't be blank"

    assist.source_url = "https://boards.greenhouse.io/acme/jobs/1"
    assert assist.valid?
    assert_equal "pending", assist.status
  end

  test "rejects unknown status and provider" do
    assist = Employment::AtsAssist.new(
      source_url: "https://jobs.lever.co/acme/abc",
      status: "submitted",
      ats_provider: "workday"
    )
    assert_not assist.valid?
    assert_includes assist.errors[:status], "is not included in the list"
    assert_includes assist.errors[:ats_provider], "is not included in the list"
  end

  test "scopes pending_or_hydrating and ready" do
    pending = Employment::AtsAssist.create!(source_url: "https://jobs.ashbyhq.com/acme/1")
    ready = Employment::AtsAssist.create!(
      source_url: "https://jobs.gem.com/acme/2",
      status: "ready"
    )

    assert_includes Employment::AtsAssist.pending_or_hydrating, pending
    assert_not_includes Employment::AtsAssist.pending_or_hydrating, ready
    assert_includes Employment::AtsAssist.ready, ready
  end

  test "in_queue excludes soft-dismissed assists" do
    open = Employment::AtsAssist.create!(source_url: "https://jobs.ashbyhq.com/acme/open")
    dismissed = Employment::AtsAssist.create!(
      source_url: "https://jobs.ashbyhq.com/acme/done",
      dismissed_at: Time.current
    )

    assert_includes Employment::AtsAssist.in_queue, open
    assert_not_includes Employment::AtsAssist.in_queue, dismissed
  end
end
