# frozen_string_literal: true

require "test_helper"

class Employment::CreateOutreachReminderTest < ActiveSupport::TestCase
  setup do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex-create-rem@r.example",
      contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: contact
    )
    @contact = contact
  end

  test "creates pending reminder and sets next_reminder_at" do
    due = 5.days.from_now.change(usec: 0)
    result = Employment::CreateOutreachReminder.new.call(
      @opp, due_at: due.iso8601, title: "Ping Alex", notes: "No reply yet"
    )
    assert result.ok?, result.error
    assert_equal "pending", result.reminder.status
    assert_equal "Ping Alex", result.reminder.title
    assert_equal due, result.reminder.due_at
    assert_equal due, @opp.reload.next_reminder_at
  end

  test "defaults title and rejects blank due_at" do
    ok = Employment::CreateOutreachReminder.new.call(@opp, due_at: 1.day.from_now.iso8601)
    assert ok.ok?
    assert_equal "Follow up", ok.reminder.title

    bad = Employment::CreateOutreachReminder.new.call(@opp, due_at: nil)
    assert_not bad.ok?
    assert_match(/due_at/i, bad.error)
  end

  test "rejects unknown contact_id" do
    result = Employment::CreateOutreachReminder.new.call(
      @opp, due_at: 1.day.from_now.iso8601, contact_id: SecureRandom.uuid
    )
    assert_not result.ok?
    assert_match(/not found/i, result.error)
  end

  test "accepts known contact_id" do
    result = Employment::CreateOutreachReminder.new.call(
      @opp, due_at: 1.day.from_now.iso8601, contact_id: @contact.id
    )
    assert result.ok?, result.error
  end
end
