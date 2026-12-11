# frozen_string_literal: true

require "test_helper"

class Employment::SnoozeOutreachReminderTest < ActiveSupport::TestCase
  setup do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex-snooze-rem@r.example",
      contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: contact
    )
    @reminder = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Ping", due_at: 1.day.from_now, status: "pending"
    )
    Employment::SyncOpportunityNextReminder.new.call(@opp)
  end

  test "snoozes pending reminder and refreshes next_reminder_at" do
    new_due = 7.days.from_now.change(usec: 0)
    result = Employment::SnoozeOutreachReminder.new.call(@reminder, due_at: new_due.iso8601)
    assert result.ok?, result.error
    assert_equal "snoozed", result.reminder.status
    assert_equal new_due, result.reminder.due_at
    assert_equal new_due, result.reminder.snooze_until
    assert_equal new_due, @opp.reload.next_reminder_at
  end

  test "reschedules already snoozed reminder" do
    @reminder.update!(status: "snoozed", snooze_until: 2.days.from_now)
    new_due = 10.days.from_now.change(usec: 0)
    result = Employment::SnoozeOutreachReminder.new.call(@reminder, due_at: new_due.iso8601)
    assert result.ok?, result.error
    assert_equal new_due, result.reminder.snooze_until
  end

  test "rejects done reminders and blank due_at" do
    @reminder.update!(status: "done", completed_at: Time.current)
    bad = Employment::SnoozeOutreachReminder.new.call(@reminder, due_at: 3.days.from_now.iso8601)
    assert_not bad.ok?

    pending = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Other", due_at: 1.day.from_now, status: "pending"
    )
    blank = Employment::SnoozeOutreachReminder.new.call(pending, due_at: "")
    assert_not blank.ok?
    assert_match(/due_at/i, blank.error)
  end
end
