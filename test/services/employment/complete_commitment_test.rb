# frozen_string_literal: true

require "test_helper"

class Employment::CompleteCommitmentTest < ActiveSupport::TestCase
  setup do
    c = Employment::OutreachContact.create!(
      full_name: "Alex", email: "a-done-cmt@r.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", stage: "conversing", primary_contact: c
    )
    @cmt = Employment::Commitment.create!(
      opportunity: @opp, owner_kind: "self", description: "Send packet", due_at: 2.days.from_now
    )
  end

  test "fulfilled done / broken broken; no cadence; reject non-open and bad outcome" do
    Employment::OutreachReminder.create!(opportunity: @opp, title: "Ping", due_at: 1.day.from_now)
    Employment::SyncOpportunityNextReminder.new.call(@opp)
    nxt, rem = @opp.reload.next_reminder_at, @opp.reminders.count

    done = Employment::CompleteCommitment.new.call(@cmt, outcome: "fulfilled")
    assert done.ok?, done.error
    assert_equal "done", done.commitment.status
    assert_equal [ nxt, rem ], [ @opp.reload.next_reminder_at, @opp.reminders.count ]

    br = Employment::CompleteCommitment.new.call(
      Employment::Commitment.create!(opportunity: @opp, owner_kind: "self", description: "Call", due_at: 1.day.from_now),
      outcome: "broken"
    )
    assert br.ok?, br.error
    assert_equal "broken", br.commitment.status

    again = Employment::CompleteCommitment.new.call(@cmt.reload, outcome: "fulfilled")
    assert_not again.ok?
    assert_match(/open/i, again.error)

    bad = Employment::CompleteCommitment.new.call(
      Employment::Commitment.create!(opportunity: @opp, owner_kind: "self", description: "x", due_at: 1.day.from_now),
      outcome: "canceled"
    )
    assert_not bad.ok?
    assert_match(/outcome/i, bad.error)
  end
end
