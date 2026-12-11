# frozen_string_literal: true

require "test_helper"

class Employment::UpdateOutreachOpportunityTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat-unpause@example.com",
      contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "manual",
      stage: "paused", primary_contact: @contact
    )
  end

  test "leaving paused schedules next auto follow-up when none open" do
    travel_to Time.zone.parse("2026-12-04 10:00:00") do
      result = Employment::UpdateOutreachOpportunity.new.call(@opp, stage: "conversing")
      assert result.ok?, result.error
      assert_equal "conversing", @opp.reload.stage

      rem = @opp.reminders.pending_or_snoozed.sole
      assert_equal Employment::LogOutreachTouch::AUTO_TITLE, rem.title
      assert_equal "auto:follow_up step=0", rem.notes
      assert_equal Date.new(2026, 12, 11), rem.due_at.to_date
      assert_equal rem.due_at, @opp.next_reminder_at
    end
  end

  test "leaving paused does not duplicate when an open reminder already exists" do
    existing = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Manual hold", due_at: 3.days.from_now, status: "pending"
    )
    Employment::SyncOpportunityNextReminder.new.call(@opp)

    assert_no_difference -> { @opp.reminders.count } do
      result = Employment::UpdateOutreachOpportunity.new.call(@opp, stage: "conversing")
      assert result.ok?, result.error
    end
    assert_equal existing.id, @opp.reminders.pending_or_snoozed.sole.id
  end

  test "moving paused to closed does not schedule" do
    result = Employment::UpdateOutreachOpportunity.new.call(@opp, stage: "closed_no_fit")
    assert result.ok?, result.error
    assert_equal "closed_no_fit", @opp.reload.stage
    assert @opp.closed_at.present?
    assert_equal 0, @opp.reminders.pending_or_snoozed.count
  end

  test "non-pause stage changes do not auto-schedule" do
    @opp.update!(stage: "conversing")
    assert_no_difference -> { @opp.reminders.count } do
      result = Employment::UpdateOutreachOpportunity.new.call(@opp, stage: "screening")
      assert result.ok?, result.error
    end
  end
end
