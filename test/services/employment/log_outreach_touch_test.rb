# frozen_string_literal: true

require "test_helper"

class Employment::LogOutreachTouchTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex-touch@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SSE",
      stage: "conversing", source: "manual", primary_contact: @contact
    )
  end

  test "creates touch and bumps last_touched_at" do
    before = @opp.last_touched_at
    result = Employment::LogOutreachTouch.new.call(
      @opp, touch_type: "email_received", notes: "Hello", contact_id: @contact.id
    )
    assert result.ok?, result.error
    assert_equal "email_received", result.touch.touch_type
    assert @opp.reload.last_touched_at >= before
    assert_equal @contact.id, result.touch.outreach_contact_id
  end

  test "invalid touch_type fails without partial row" do
    assert_no_difference -> { Employment::OutreachTouch.count } do
      result = Employment::LogOutreachTouch.new.call(
        @opp, touch_type: "sms", notes: "nope"
      )
      assert_not result.ok?
    end
  end

  test "email_sent on open opportunity schedules follow-up reminder" do
    result = Employment::LogOutreachTouch.new.call(
      @opp, touch_type: "email_sent", notes: "Sent intro"
    )
    assert result.ok?, result.error
    reminder = @opp.reminders.pending_or_snoozed.sole
    assert_equal Employment::LogOutreachTouch::AUTO_TITLE, reminder.title
    assert @opp.reload.next_reminder_at.present?
    assert_no_difference -> { @opp.reminders.count } do
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "Again")
    end
  end

  test "call and other outbound types also schedule follow-up" do
    %w[call other].each do |touch_type|
      opp = Employment::OutreachOpportunity.create!(
        company_name: "Co-#{touch_type}", role_title: "SSE",
        stage: "conversing", source: "manual", primary_contact: @contact
      )
      result = Employment::LogOutreachTouch.new.call(
        opp, touch_type: touch_type, notes: "Outbound #{touch_type}"
      )
      assert result.ok?, result.error
      reminder = opp.reminders.pending_or_snoozed.sole
      assert_equal Employment::LogOutreachTouch::AUTO_TITLE, reminder.title
    end
  end

  test "OUTBOUND_FOLLOW_UP_TYPES covers every non-inbound type" do
    expected = %w[email_sent message_sent call other]
    assert_equal expected, Employment::OutreachTouch::OUTBOUND_FOLLOW_UP_TYPES
    assert_empty(
      Employment::OutreachTouch::OUTBOUND_FOLLOW_UP_TYPES &
        Employment::OutreachTouch::INBOUND_CLEAR_TYPES
    )
  end

  test "email_received completes auto follow-up reminder" do
    Employment::LogOutreachTouch.new.call(@opp, touch_type: "message_sent", notes: "Ping")
    reminder = @opp.reminders.pending_or_snoozed.sole
    Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_received", notes: "Reply")
    assert_equal "done", reminder.reload.status
    assert_nil @opp.reload.next_reminder_at
  end

  test "closed opportunity does not auto-schedule" do
    @opp.update!(stage: "closed_no_fit", closed_at: Time.current)
    Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "Late")
    assert_equal 0, @opp.reminders.count
  end

  test "paused opportunity does not auto-schedule" do
    @opp.update!(stage: "paused")
    Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "Hold")
    assert_equal 0, @opp.reminders.count
  end

  test "escalating gaps from prior done auto reminders; inbound resets streak" do
    travel_to Time.zone.parse("2026-12-04 10:00:00") do
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "1")
      first = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2026, 12, 11), first.due_at.to_date
      assert_equal "auto:follow_up step=0", first.notes

      Employment::CompleteOutreachReminder.new.call(first)
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "2")
      second = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2026, 12, 11), second.due_at.to_date # +7 calendar
      assert_equal "auto:follow_up step=1", second.notes

      Employment::CompleteOutreachReminder.new.call(second)
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "3")
      third = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2026, 12, 18), third.due_at.to_date # +14 calendar
      assert_equal "auto:follow_up step=2", third.notes

      Employment::CompleteOutreachReminder.new.call(third)
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "4")
      fourth = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2027, 1, 3), fourth.due_at.to_date # +30 calendar
      assert_equal "auto:follow_up step=3", fourth.notes

      Employment::CompleteOutreachReminder.new.call(fourth)
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "5")
      fifth = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2027, 1, 3), fifth.due_at.to_date # still +30
      assert_equal "auto:follow_up step=4", fifth.notes

      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_received", notes: "Reply")
      assert_equal "done", fifth.reload.status
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "Restart")
      restart = @opp.reminders.pending_or_snoozed.sole
      assert_equal Date.new(2026, 12, 11), restart.due_at.to_date
      assert_equal "auto:follow_up step=0", restart.notes
    end
  end
end
