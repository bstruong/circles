# frozen_string_literal: true

require "test_helper"

class Employment::UpdateInterviewStageTest < ActiveSupport::TestCase
  setup do
    template = Employment::SeedDefaultStageTemplate.new.call
    contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat-uis@c.example",
      contact_kind: "recruiter", company_name: "Acme"
    )
    lead = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: contact
    )
    process = Employment::ConvertLeadToInterviewProcess.new.call(lead).process
    @stage = process.stages.first
    @interviewer = contact
  end

  test "updates allowed fields and rejects invalid status" do
    when_at = 2.days.from_now.change(usec: 0)
    result = Employment::UpdateInterviewStage.new.call(
      @stage, status: "scheduled", scheduled_at: when_at.iso8601,
      outcome: "pass", notes: "Strong", interviewer_contact_id: @interviewer.id
    )
    assert result.ok?, result.error
    stage = result.stage.reload
    assert_equal "scheduled", stage.status
    assert_equal when_at, stage.scheduled_at.change(usec: 0)
    assert_equal "pass", stage.outcome
    assert_equal "Strong", stage.notes
    assert_equal @interviewer.id, stage.interviewer_contact_id

    bad = Employment::UpdateInterviewStage.new.call(@stage, status: "nope")
    assert_not bad.ok?
  end
end
