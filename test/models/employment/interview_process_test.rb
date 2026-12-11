# frozen_string_literal: true

require "test_helper"

class Employment::InterviewProcessTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat@c.example", contact_kind: "recruiter", company_name: "Acme"
    )
    @lead = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: @contact
    )
    @resume = Employment::Document.create!(
      kind: "resume", label: "R", fingerprint: SecureRandom.hex(32), source: "upload"
    )
    @app = Employment::Application.create!(
      company_name: "Acme", role_title: "SE", ats_provider: "other", resume_document: @resume,
      jd_url: "https://example.com/jobs/acme-interview-xor"
    )
  end

  test "validates status; XOR origin at model and DB" do
    ok = Employment::InterviewProcess.create!(
      company_name: "Acme", role_title: "SE", source_lead: @lead
    )
    assert_equal "active", ok.status

    both = Employment::InterviewProcess.new(
      company_name: "X", role_title: "Y", source_lead: @lead, source_application: @app
    )
    assert_not both.valid?
    assert_includes both.errors[:base].join, "exactly one"

    none = Employment::InterviewProcess.new(company_name: "X", role_title: "Y")
    assert_not none.valid?

    bad = Employment::InterviewProcess.new(
      company_name: "X", role_title: "Y", status: "maybe", source_lead: @lead
    )
    assert_not bad.valid?
    assert_includes bad.errors[:status], "is not included in the list"

    assert_raises(ActiveRecord::StatementInvalid) do
      Employment::InterviewProcess.insert!({
        id: SecureRandom.uuid, company_name: "X", role_title: "Y", status: "active",
        created_at: Time.current, updated_at: Time.current
      })
    end
    assert_raises(ActiveRecord::StatementInvalid) do
      Employment::InterviewProcess.insert!({
        id: SecureRandom.uuid, company_name: "X", role_title: "Y", status: "active",
        source_lead_id: @lead.id, source_application_id: @app.id,
        created_at: Time.current, updated_at: Time.current
      })
    end
  end

  test "stages belong to process; optional interviewer; rejects bad kind/status" do
    process = Employment::InterviewProcess.create!(
      company_name: "Acme", role_title: "SE", source_application: @app
    )
    stage = process.stages.create!(
      position: 1, stage_kind: "phone_screen", label: "Phone", interviewer_contact: @contact
    )
    assert_equal "planned", stage.status
    assert_equal @contact, stage.interviewer_contact

    bad = process.stages.new(position: 2, stage_kind: "panel", label: "X", status: "maybe")
    assert_not bad.valid?
    assert_includes bad.errors[:stage_kind], "is not included in the list"
    assert_includes bad.errors[:status], "is not included in the list"

    process.stages.create!(position: 2, stage_kind: "technical", label: "Tech")
    assert_raises(ActiveRecord::RecordInvalid) do
      process.stages.create!(position: 2, stage_kind: "onsite", label: "Dup")
    end
  end
end
