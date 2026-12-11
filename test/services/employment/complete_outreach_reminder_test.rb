# frozen_string_literal: true

require "test_helper"

class Employment::CompleteOutreachReminderTest < ActiveSupport::TestCase
  setup do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex-done-rem@r.example",
      contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: contact
    )
  end

  test "marks done and chains next auto follow-up when opportunity still open" do
    travel_to Time.zone.parse("2026-12-04 10:00:00") do
      reminder = Employment::OutreachReminder.create!(
        opportunity: @opp, title: "Ping", due_at: 1.day.from_now, status: "pending"
      )
      Employment::SyncOpportunityNextReminder.new.call(@opp)

      result = Employment::CompleteOutreachReminder.new.call(reminder)
      assert result.ok?, result.error
      assert_equal "done", result.reminder.status
      assert result.reminder.completed_at.present?

      nxt = @opp.reminders.pending_or_snoozed.sole
      assert_equal Employment::LogOutreachTouch::AUTO_TITLE, nxt.title
      assert_equal "auto:follow_up step=0", nxt.notes
      assert_equal Date.new(2026, 12, 11), nxt.due_at.to_date
      assert_equal nxt.due_at, @opp.reload.next_reminder_at
    end
  end

  test "keeps earliest remaining open reminder and does not duplicate" do
    first = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Soon", due_at: 2.days.from_now.change(usec: 0), status: "pending"
    )
    later = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Later", due_at: 5.days.from_now.change(usec: 0), status: "pending"
    )
    Employment::SyncOpportunityNextReminder.new.call(@opp)

    assert_no_difference -> { @opp.reminders.count } do
      Employment::CompleteOutreachReminder.new.call(first)
    end
    assert_equal later.due_at, @opp.reload.next_reminder_at
  end

  test "schedule_next false completes without chaining" do
    reminder = Employment::OutreachReminder.create!(
      opportunity: @opp, title: Employment::LogOutreachTouch::AUTO_TITLE,
      due_at: 1.day.from_now, status: "pending", notes: "auto:follow_up step=0"
    )
    Employment::CompleteOutreachReminder.new.call(reminder, schedule_next: false)
    assert_equal "done", reminder.reload.status
    assert_equal 0, @opp.reminders.pending_or_snoozed.count
    assert_nil @opp.reload.next_reminder_at
  end

  test "does not chain when opportunity is closed or paused" do
    reminder = Employment::OutreachReminder.create!(
      opportunity: @opp, title: Employment::LogOutreachTouch::AUTO_TITLE,
      due_at: 1.day.from_now, status: "pending", notes: "auto:follow_up step=0"
    )
    @opp.update!(stage: "closed_hired_elsewhere", closed_at: Time.current)
    Employment::CompleteOutreachReminder.new.call(reminder)
    assert_equal 0, @opp.reminders.pending_or_snoozed.count

    @opp.update!(stage: "paused", closed_at: nil)
    again = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Manual", due_at: 1.day.from_now, status: "pending"
    )
    Employment::CompleteOutreachReminder.new.call(again)
    assert_equal 0, @opp.reminders.pending_or_snoozed.count
  end

  test "long-running complete chain keeps scheduling monthly steps" do
    travel_to Time.zone.parse("2026-01-15 09:00:00") do
      Employment::LogOutreachTouch.new.call(@opp, touch_type: "email_sent", notes: "start")
      current = @opp.reminders.pending_or_snoozed.sole
      assert_equal "auto:follow_up step=0", current.notes

      5.times do |i|
        Employment::CompleteOutreachReminder.new.call(current)
        current = @opp.reminders.pending_or_snoozed.sole
        expected_step = i + 1
        assert_equal "auto:follow_up step=#{expected_step}", current.notes
        if expected_step >= 3
          assert_equal Date.new(2026, 2, 14), current.due_at.to_date # +30 from Jan 15
        end
      end
      assert_equal 30, Employment::FollowUpCadence.gap_for(5).amount
    end
  end
end
