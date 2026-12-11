# frozen_string_literal: true

require "test_helper"
require Rails.root.join("scripts/inventory_missing_follow_ups")

# Red→green — dry-run inventory of open (non-paused) opportunities missing a next step.
class InventoryMissingFollowUpsTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Inv Contact", email: "inv-missing-fu@r.example",
      contact_kind: "recruiter", company_name: "InvCo"
    )
  end

  def make_opp!(company:, stage: "conversing", last_touched_at: Time.zone.parse("2026-12-01 10:00:00"))
    Employment::OutreachOpportunity.create!(
      company_name: company, role_title: "SE", source: "email",
      stage: stage, primary_contact: @contact, last_touched_at: last_touched_at
    )
  end

  test "lists open non-paused opps with zero pending_or_snoozed reminders" do
    missing = make_opp!(company: "MissingCo")
    has_open = make_opp!(company: "HasOpen")
    Employment::OutreachReminder.create!(
      opportunity: has_open, title: "Ping", due_at: 2.days.from_now, status: "pending"
    )
    closed = make_opp!(company: "ClosedCo", stage: "closed_no_fit")
    paused = make_opp!(company: "PausedCo", stage: "paused")
    ids = Employment::InventoryMissingFollowUps.call.rows.map { |r| r[:id] }
    assert_equal [ missing.id ], ids
    refute_includes ids, has_open.id
    refute_includes ids, closed.id
    refute_includes ids, paused.id
  end

  test "row includes next_step and proposed_due_at from FollowUpCadence" do
    # Before touched+7d so proposed_due_at is not clamped to now.
    travel_to Time.zone.parse("2026-12-05 12:00:00") do
      touched = Time.zone.parse("2026-12-01 10:00:00")
      opp = make_opp!(company: "StepCo", last_touched_at: touched)
      Employment::OutreachReminder.create!(
        opportunity: opp, title: Employment::LogOutreachTouch::AUTO_TITLE,
        due_at: touched + 5.days, status: "done", completed_at: touched + 1.day,
        notes: "auto:follow_up step=0"
      )
      row = Employment::InventoryMissingFollowUps.call.rows.find { |r| r[:id] == opp.id }
      assert row
      assert_equal 1, row[:next_step]
      assert_equal Employment::FollowUpCadence.due_at(from: touched, step: 1), row[:proposed_due_at]
      assert_equal "StepCo", row[:company_name]
      assert_equal "conversing", row[:stage]
    end
  end

  test "clamps proposed_due_at from Time.current when last_touched ladder is past" do
    travel_to Time.zone.parse("2026-12-20 09:00:00") do
      opp = make_opp!(company: "ClampCo", last_touched_at: Time.zone.parse("2026-11-01 10:00:00"))
      row = Employment::InventoryMissingFollowUps.call.rows.find { |r| r[:id] == opp.id }
      assert_equal 0, row[:next_step]
      assert_equal Employment::FollowUpCadence.due_at(from: Time.current, step: 0), row[:proposed_due_at]
    end
  end

  test "call is read-only" do
    opp = make_opp!(company: "StableCo")
    before = [ Employment::OutreachOpportunity.count, Employment::OutreachReminder.count, opp.reload.updated_at ]
    Employment::InventoryMissingFollowUps.call
    assert_equal before,
      [ Employment::OutreachOpportunity.count, Employment::OutreachReminder.count, opp.reload.updated_at ]
  end

  test "format_report includes missing_count and opportunity ids" do
    opp = make_opp!(company: "FmtCo")
    text = Employment::InventoryMissingFollowUps.format_report(Employment::InventoryMissingFollowUps.call)
    assert_match(/missing_count:\s*1/i, text)
    assert_includes text, opp.id.to_s
    assert_includes text, "FmtCo"
  end

  test "script source has no mutating SQL keywords" do
    src = Rails.root.join("scripts/inventory_missing_follow_ups.rb").read
    refute_match(/\b(INSERT|UPDATE|DELETE|TRUNCATE|ALTER|DROP)\b/i, src)
  end
end
