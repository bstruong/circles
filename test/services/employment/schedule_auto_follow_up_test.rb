# frozen_string_literal: true

require "test_helper"

# Red→green — ScheduleAutoFollowUp clamps past ladder dues to Time.current.
class Employment::ScheduleAutoFollowUpTest < ActiveSupport::TestCase
  setup do
    contact = Employment::OutreachContact.create!(
      full_name: "Clamp Contact", email: "clamp-safu@r.example",
      contact_kind: "recruiter", company_name: "ClampCo"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "ClampCo", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: contact,
      last_touched_at: Time.zone.parse("2026-10-01 10:00:00")
    )
  end

  test "clamps due_at from Time.current when ladder from is already past" do
    travel_to Time.zone.parse("2026-12-10 09:00:00") do
      from = 60.days.ago
      reminder = Employment::ScheduleAutoFollowUp.new.call(@opp, from: from)
      assert reminder.present?
      assert_equal Employment::LogOutreachTouch::AUTO_TITLE, reminder.title
      assert_equal "pending", reminder.status
      assert_equal 1, @opp.reminders.pending_or_snoozed.count

      step = Employment::FollowUpCadence.next_step_index(
        @opp, auto_title: Employment::LogOutreachTouch::AUTO_TITLE
      )
      expected = Employment::FollowUpCadence.due_at(from: Time.current, step: step)
      stale = Employment::FollowUpCadence.due_at(from: from, step: step)
      assert stale < Time.current
      assert_equal expected, reminder.due_at
      assert reminder.due_at >= Time.current
    end
  end

  test "happy path from now leaves due_at unclamped" do
    travel_to Time.zone.parse("2026-12-10 09:00:00") do
      reminder = Employment::ScheduleAutoFollowUp.new.call(@opp, from: Time.current)
      step = Employment::FollowUpCadence.next_step_index(
        @opp, auto_title: Employment::LogOutreachTouch::AUTO_TITLE
      )
      assert_equal Employment::FollowUpCadence.due_at(from: Time.current, step: step), reminder.due_at
    end
  end

  test "no-ops when an open reminder already exists" do
    Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Manual", due_at: 2.days.from_now, status: "pending"
    )
    assert_no_difference -> { @opp.reminders.count } do
      assert_nil Employment::ScheduleAutoFollowUp.new.call(@opp, from: 60.days.ago)
    end
  end

  test "no-ops when opportunity stage is stopped" do
    @opp.update!(stage: "paused")
    assert_nil Employment::ScheduleAutoFollowUp.new.call(@opp, from: 60.days.ago)
    assert_equal 0, @opp.reminders.pending_or_snoozed.count

    @opp.update!(stage: "closed_no_fit", closed_at: Time.current)
    assert_nil Employment::ScheduleAutoFollowUp.new.call(@opp, from: 60.days.ago)
    assert_equal 0, @opp.reminders.pending_or_snoozed.count
  end
end
