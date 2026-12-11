# frozen_string_literal: true

require "test_helper"

class Employment::FollowUpCadenceTest < ActiveSupport::TestCase
  test "step 0 uses profile business days and skips weekends" do
    friday = Time.zone.parse("2026-12-04 10:00:00")
    gap = Employment::FollowUpCadence.gap_for(0)
    assert_equal 5, gap.amount
    assert_equal :business, gap.kind

    due = Employment::FollowUpCadence.due_at(from: friday, step: 0)
    assert_equal Date.new(2026, 12, 11), due.to_date # Fri + 5 business = next Fri
  end

  test "steps 1 and 2 use calendar day gaps" do
    start = Time.zone.parse("2026-12-04 10:00:00") # Friday

    assert_equal [ 7, :calendar ], Employment::FollowUpCadence.gap_for(1).then { |g| [ g.amount, g.kind ] }
    assert_equal [ 14, :calendar ], Employment::FollowUpCadence.gap_for(2).then { |g| [ g.amount, g.kind ] }

    assert_equal Date.new(2026, 12, 11), Employment::FollowUpCadence.due_at(from: start, step: 1).to_date
    assert_equal Date.new(2026, 12, 18), Employment::FollowUpCadence.due_at(from: start, step: 2).to_date
  end

  test "long-running chain keeps scheduling monthly calendar steps indefinitely" do
    start = Time.zone.parse("2026-01-15 09:00:00")
    [ 3, 4, 5, 12, 100 ].each do |step|
      gap = Employment::FollowUpCadence.gap_for(step)
      assert_equal 30, gap.amount, "step #{step}"
      assert_equal :calendar, gap.kind, "step #{step}"
      assert_equal start.to_date + 30, Employment::FollowUpCadence.due_at(from: start, step: step).to_date
    end
  end

  test "stop? only for closed stages and paused" do
    contact = Employment::OutreachContact.create!(
      full_name: "Cadence Stop", email: "cadence-stop@example.com",
      contact_kind: "recruiter", company_name: "X"
    )
    opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "manual",
      stage: "conversing", primary_contact: contact
    )

    assert_not Employment::FollowUpCadence.stop?(opp)

    %w[inbound_new conversing screening interviewing offer].each do |stage|
      opp.update!(stage: stage, closed_at: nil)
      assert_not Employment::FollowUpCadence.stop?(opp), stage
    end

    opp.update!(stage: "paused", closed_at: nil)
    assert Employment::FollowUpCadence.stop?(opp)

    Employment::OutreachOpportunity::CLOSED.each do |stage|
      opp.update!(stage: stage, closed_at: Time.current)
      assert Employment::FollowUpCadence.stop?(opp), stage
    end
  end

  test "rejects negative step" do
    assert_raises(ArgumentError) { Employment::FollowUpCadence.gap_for(-1) }
  end
end
