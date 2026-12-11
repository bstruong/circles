# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::InterviewProcessToolsTest < ActiveSupport::TestCase
  setup do
    @template = Employment::SeedDefaultStageTemplate.new.call
    @contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat-mcp-ip@c.example",
      contact_kind: "recruiter", company_name: "Acme"
    )
    @lead = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: @contact
    )
    @resume = Employment::Document.create!(
      kind: "resume", label: "R", fingerprint: SecureRandom.hex(32), source: "upload"
    )
    @app = Employment::Application.create!(
      company_name: "Beta", role_title: "FDE", ats_provider: "other",
      status: "applied", resume_document: @resume,
      jd_url: "https://example.com/jobs/beta-interview-mcp"
    )
  end

  test "create from lead/application, get, list, and errors" do
    from_lead = call_json(
      Circles::Mcp::EmploymentWriteTools::InterviewProcessCreateFromLead, lead_id: @lead.id
    )
    assert_equal @lead.id, from_lead["source_lead_id"]
    assert_equal @template.steps.size, from_lead["stages"].size
    assert_equal "converted", @lead.reload.stage
    got = call_json(Circles::Mcp::EmploymentReadTools::InterviewProcessGet, id: from_lead["id"])
    assert_equal from_lead["id"], got["id"]
    listed = call_json(Circles::Mcp::EmploymentReadTools::InterviewProcessList, status: "active")
    assert listed["interview_processes"].any? { |p| p["id"] == from_lead["id"] }

    from_app = call_json(
      Circles::Mcp::EmploymentWriteTools::InterviewProcessCreateFromApplication,
      application_id: @app.id
    )
    assert_equal @app.id, from_app["source_application_id"]
    assert_equal "interview", @app.reload.status
    assert Circles::Mcp::EmploymentWriteTools::InterviewProcessCreateFromApplication.call(
      application_id: @app.id, server_context: {}
    ).error?
    assert Circles::Mcp::EmploymentWriteTools::InterviewProcessCreateFromLead.call(
      lead_id: SecureRandom.uuid, server_context: {}
    ).error?
  end

  private

  def call_json(tool, **args)
    response = tool.call(**args, server_context: {})
    refute response.error?, -> { response.content.inspect }
    JSON.parse(response.content.first[:text] || response.content.first["text"])
  end
end
