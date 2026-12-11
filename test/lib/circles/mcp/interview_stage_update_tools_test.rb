# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::InterviewStageUpdateToolsTest < ActiveSupport::TestCase
  setup do
    Employment::SeedDefaultStageTemplate.new.call
    contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat-isu@c.example",
      contact_kind: "recruiter", company_name: "Acme"
    )
    lead = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: contact
    )
    process = call_json(
      Circles::Mcp::EmploymentWriteTools::InterviewProcessCreateFromLead, lead_id: lead.id
    )
    @stage_id = process["stages"].first["id"]
  end

  test "interview_stage_update patches status and errors on missing" do
    assert_includes Circles::Mcp.tools.map(&:name_value), "employment.interview_stage_update"
    body = call_json(
      Circles::Mcp::EmploymentWriteTools::InterviewStageUpdate,
      id: @stage_id, status: "done", outcome: "strong hire", notes: "Ship it"
    )
    assert_equal "done", body["status"]
    assert_equal "strong hire", body["outcome"]
    assert_equal "Ship it", body["notes"]
    assert Circles::Mcp::EmploymentWriteTools::InterviewStageUpdate.call(
      id: SecureRandom.uuid, status: "done", server_context: {}
    ).error?
  end

  private

  def call_json(tool, **args)
    response = tool.call(**args, server_context: {})
    refute response.error?, -> { response.content.inspect }
    JSON.parse(response.content.first[:text] || response.content.first["text"])
  end
end
