# frozen_string_literal: true

require "test_helper"

class Employment::CommitmentsOverdueTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "a-od@r.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: @contact
    )
  end

  test "lists open past-due by days overdue; contact nudge idempotent; self no nudge; owner filter" do
    travel_to Time.zone.parse("2026-12-10 12:00:00") do
      older = Employment::Commitment.create!(
        opportunity: @opp, contact: @contact, owner_kind: "contact",
        description: "Intro", due_at: 5.days.ago
      )
      newer = Employment::Commitment.create!(
        opportunity: @opp, owner_kind: "self", description: "Send packet", due_at: 1.day.ago
      )
      Employment::Commitment.create!(
        opportunity: @opp, owner_kind: "self", description: "Future", due_at: 2.days.from_now
      )

      result = Employment::CommitmentsOverdue.new.call
      assert result.ok?, result.error
      ids = result.commitments.map { |r| r[:id] || r["id"] }
      assert_equal [ older.id, newer.id ], ids
      first = result.commitments.first
      assert_equal "Acme", first[:company_name] || first["company_name"]
      assert_equal 5, first[:days_overdue] || first["days_overdue"]
      assert_equal 1, @opp.reminders.pending_or_snoozed.where(source_commitment_id: older.id).count
      assert_equal 0, @opp.reminders.where(source_commitment_id: newer.id).count

      Employment::CommitmentsOverdue.new.call
      assert_equal 1, @opp.reminders.pending_or_snoozed.where(source_commitment_id: older.id).count

      only_self = Employment::CommitmentsOverdue.new.call(owner: "self")
      assert_equal [ newer.id ], only_self.commitments.map { |r| r[:id] || r["id"] }

      bad = Employment::CommitmentsOverdue.new.call(owner: "team")
      assert_not bad.ok?
      assert_match(/owner/i, bad.error)
    end
  end
end
