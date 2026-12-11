# frozen_string_literal: true

require "test_helper"

class Employment::OutreachReminderTest < ActiveSupport::TestCase
  setup do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex@r.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: contact
    )
  end

  test "requires opportunity title due_at; defaults status pending" do
    r = Employment::OutreachReminder.new
    assert_not r.valid?
    assert_includes r.errors[:title], "can't be blank"
    assert_includes r.errors[:due_at], "can't be blank"
    assert r.errors[:opportunity].any?

    ok = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Ping Alex", due_at: 5.days.from_now
    )
    assert_equal "pending", ok.status
  end

  test "snoozed needs snooze_until; done needs completed_at" do
    snooze = Employment::OutreachReminder.new(
      opportunity: @opp, title: "S", due_at: 1.day.from_now, status: "snoozed"
    )
    assert_not snooze.valid?
    assert_includes snooze.errors[:snooze_until], "can't be blank"

    done = Employment::OutreachReminder.new(
      opportunity: @opp, title: "D", due_at: 1.day.ago, status: "done"
    )
    assert_not done.valid?
    assert_includes done.errors[:completed_at], "can't be blank"
  end
end
