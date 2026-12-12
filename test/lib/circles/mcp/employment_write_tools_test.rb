# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::EmploymentWriteToolsTest < ActiveSupport::TestCase
  setup do
    Employment::SeedCatalogDocuments.new.call
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex-m3@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
    @board = Employment::AtsBoard.create!(name: "GH", ats: "greenhouse")
    @job = Employment::Job.create!(
      ats_board: @board, external_id: "m3-1", title: "Platform Eng", status: "inbox"
    )
  end

  test "write tool catalog names registered" do
    names = Circles::Mcp.tools.map(&:name_value)
    %w[
      employment.apply_log_create employment.apply_log_create_batch employment.apply_log_update_status
      employment.apply_log_update_status_batch
      employment.outreach_contact_create employment.outreach_contact_update
      employment.lead_create employment.lead_set_stage
      employment.outreach_opportunity_create
      employment.outreach_opportunity_set_stage employment.outreach_touch_log
      employment.outreach_reminder_create employment.outreach_reminder_snooze
      employment.outreach_reminder_complete
      employment.commitment_create employment.commitment_complete
      employment.board_jobs_update_status employment.pipeline_update_status
    ].each { |n| assert_includes names, n }
  end

  test "commitment_create and commitment_complete round-trip" do
    opp = Employment::OutreachOpportunity.create!(
      company_name: "CmtCo", role_title: "SE", source: "email", primary_contact: @contact
    )
    created = call_json(
      Circles::Mcp::EmploymentWriteTools::CommitmentCreate,
      opportunity_id: opp.id, owner_kind: "self", description: "Send intro",
      due_at: 2.days.from_now.iso8601
    )
    assert_equal "open", created["status"]
    assert_equal opp.id, created["outreach_opportunity_id"]
    done = call_json(
      Circles::Mcp::EmploymentWriteTools::CommitmentComplete,
      id: created["id"], outcome: "fulfilled"
    )
    assert_equal "done", done["status"]
  end


  test "apply_log_update_status_batch schema and call shapes" do
    schema = Circles::Mcp::EmploymentWriteTools::ApplyLogUpdateStatusBatch.input_schema.to_h
    assert_equal [ "updates" ], schema[:required]
    assert_equal "array", schema.dig(:properties, :updates, :type)

    a = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogCreate,
      company_name: "BatchUpA", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
      jd_url: "https://example.com/jobs/batch-up-a"
    )
    b = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogCreate,
      company_name: "BatchUpB", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
      jd_url: "https://example.com/jobs/batch-up-b"
    )
    ok = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogUpdateStatusBatch,
      updates: [
        { id: a["id"], status: "applied" },
        { "id" => b["id"], "status" => "interview", "next_action" => "Prep" }
      ]
    )
    assert_equal 2, ok["summary"]["updated_count"]
    assert_equal 0, ok["summary"]["error_count"]
    assert_equal 2, ok["summary"]["total"]
    assert_empty ok["errors"]
    assert_equal "applied", ok["updated"].first["status"]

    mixed = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogUpdateStatusBatch,
      updates: [
        { id: a["id"], status: "offer" },
        { id: SecureRandom.uuid, status: "applied" }
      ]
    )
    assert_equal 1, mixed["summary"]["updated_count"]
    assert_equal 1, mixed["summary"]["error_count"]
    assert mixed["errors"].first["error"].present?
    assert_equal "not_found", mixed["errors"].first["code"]

    empty = Circles::Mcp::EmploymentWriteTools::ApplyLogUpdateStatusBatch.call(
      updates: [], server_context: {}
    )
    assert empty.error?
  end

  test "pipeline_update_status description distinguishes board jobs" do
    desc = Circles::Mcp::EmploymentWriteTools::PipelineUpdateStatus.description_value.to_s
    assert_match(/board/i, desc)
    assert_match(/Employment::Job|jobs table/i, desc)
    assert_match(/not .*apply log/i, desc)
    assert_match(/outreach/i, desc)
  end

  test "board_jobs_update_status is primary; pipeline_update_status alias deprecated" do
    by_name = Circles::Mcp.tools.index_by(&:name_value)
    primary = by_name.fetch("employment.board_jobs_update_status")
    alias_t = by_name.fetch("employment.pipeline_update_status")
    pdesc = primary.description_value.to_s
    assert_match(/board/i, pdesc)
    assert_match(/Employment::Job|jobs table/i, pdesc)
    refute_match(/\bdeprecated\b/i, pdesc)
    adesc = alias_t.description_value.to_s
    assert_match(/deprecated/i, adesc)
    assert_match(/board_jobs_update_status/, adesc)
    body = call_json(primary, job_id: @job.id, status: "interested")
    assert_equal "interested", body["status"]
  end

  test "lead_create/set_stage are primary; outreach_opportunity_* aliases deprecated" do
    by_name = Circles::Mcp.tools.index_by(&:name_value)
    refute_match(/\bdeprecated\b/i, by_name.fetch("employment.lead_create").description_value.to_s)
    assert_match(/deprecated.*lead_create/i, by_name.fetch("employment.outreach_opportunity_create").description_value.to_s)
    assert_match(/deprecated.*lead_set_stage/i, by_name.fetch("employment.outreach_opportunity_set_stage").description_value.to_s)
    body = call_json(by_name.fetch("employment.lead_create"),
      company_name: "LeadCo", role_title: "SSE", primary_contact_id: @contact.id)
    assert_equal "LeadCo", body["company_name"]
    moved = call_json(by_name.fetch("employment.lead_set_stage"), opportunity_id: body["id"], stage: "screening")
    assert_equal "screening", moved["stage"]
  end

  test "apply_log_create_batch schema requires applications" do
    schema = Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch.input_schema.to_h
    assert_equal [ "applications" ], schema[:required]
    assert_equal "array", schema.dig(:properties, :applications, :type)
    assert_includes schema.dig(:properties, :applications, :items, :required), "jd_url"
  end

  test "apply_log_create schema requires jd_url" do
    schema = Circles::Mcp::EmploymentWriteTools::ApplyLogCreate.input_schema.to_h
    assert_includes schema[:required], "jd_url"
  end

  test "apply_log_create_batch happy path creates two" do
    resp = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch,
      applications: [
        { company_name: "BatchA", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
          jd_url: "https://example.com/a" },
        { company_name: "BatchB", role_title: "FDE", ats_provider: "ashby", resume_variant: "fde", jd_url: "https://example.com/b" }
      ]
    )
    assert_equal 2, resp["summary"]["created_count"]
    assert_equal 0, resp["summary"]["error_count"]
    assert_equal 2, resp["summary"]["total"]
    assert_empty resp["errors"]
    assert resp["created"].all? { |a| a["company_name"] }
  end

  test "apply_log_create_batch mixed batch returns isError false" do
    resp = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch,
      applications: [
        { company_name: "", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
          jd_url: "https://example.com/mixed-bad" },
        { company_name: "MixedOk", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
          jd_url: "https://example.com/mixed-ok" }
      ]
    )
    refute resp["summary"]["error_count"] == 0 # has per-item errors
    assert_equal 1, resp["summary"]["created_count"]
    refute_empty resp["errors"]
  end

  test "apply_log_create_batch empty array is isError" do
    resp = Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch.call(
      applications: [], server_context: {}
    )
    assert resp.error?
  end

  test "apply_log_create_batch oversize is isError" do
    items = 26.times.map { |i|
      { company_name: "Oversize#{i}", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
        jd_url: "https://example.com/oversize-#{i}" }
    }
    resp = Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch.call(
      applications: items, server_context: {}
    )
    assert resp.error?
  end

  test "apply_log_create_batch same-batch duplicate jd_url is isError" do
    url = "https://example.com/jobs/dup-batch"
    resp = Circles::Mcp::EmploymentWriteTools::ApplyLogCreateBatch.call(
      applications: [
        { company_name: "First", role_title: "SSE", ats_provider: "other", resume_variant: "swe", jd_url: url },
        { company_name: "Second", role_title: "SSE", ats_provider: "other", resume_variant: "swe", jd_url: url }
      ],
      server_context: {}
    )
    assert resp.error?
  end

  test "reminder create and snooze schemas require due_at" do
    create = Circles::Mcp::EmploymentWriteTools::OutreachReminderCreate.input_schema.to_h
    assert_includes create[:required], "due_at"
    refute_includes create[:required], "opportunity_id"
    assert create.dig(:properties, :id) && create.dig(:properties, :opportunity_id)
    assert create.dig(:properties, :contact_id)
    assert create.dig(:properties, :notes)

    snooze = Circles::Mcp::EmploymentWriteTools::OutreachReminderSnooze.input_schema.to_h
    assert_equal %w[id due_at], snooze[:required]
  end

  test "write tools dual-accept id and opportunity_id" do
    set_stage = Circles::Mcp::EmploymentWriteTools::OutreachOpportunitySetStage.input_schema.to_h
    touch = Circles::Mcp::EmploymentWriteTools::OutreachTouchLog.input_schema.to_h
    [ set_stage, touch ].each do |schema|
      assert schema.dig(:properties, :id)
      assert schema.dig(:properties, :opportunity_id)
      refute_includes schema[:required], "id"
      refute_includes schema[:required], "opportunity_id"
    end
    assert_includes set_stage[:required], "stage"
    assert_includes touch[:required], "touch_type"

    opp = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachOpportunityCreate,
      company_name: "AliasCo", role_title: "SSE", primary_contact_id: @contact.id
    )
    staged = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachOpportunitySetStage,
      opportunity_id: opp["id"], stage: "conversing"
    )
    assert_equal "conversing", staged["stage"]

    touch_row = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachTouchLog,
      id: opp["id"], touch_type: "email_sent", notes: "Pinged"
    )
    assert_equal "email_sent", touch_row["touch_type"]

    due = 3.days.from_now.change(usec: 0)
    reminder = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachReminderCreate,
      id: opp["id"], due_at: due.iso8601, notes: "Check in"
    )
    assert_equal opp["id"], reminder["outreach_opportunity_id"]

    missing = Circles::Mcp::EmploymentWriteTools::OutreachTouchLog.call(
      touch_type: "email_sent", notes: "x", server_context: {}
    )
    assert missing.error?
    text = missing.content.first[:text] || missing.content.first["text"]
    assert_match(/opportunity_id/i, text)
    assert_match(/\bid\b/i, text)
  end

  test "schemas advertise model enums for contact kind stage and source" do
    contact_create = Circles::Mcp::EmploymentWriteTools::OutreachContactCreate.input_schema.to_h
    assert_equal Employment::OutreachContact::KINDS, contact_create.dig(:properties, :contact_kind, :enum)

    contact_update = Circles::Mcp::EmploymentWriteTools::OutreachContactUpdate.input_schema.to_h
    assert_equal Employment::OutreachContact::KINDS, contact_update.dig(:properties, :contact_kind, :enum)

    opp_create = Circles::Mcp::EmploymentWriteTools::OutreachOpportunityCreate.input_schema.to_h
    assert_equal Employment::OutreachOpportunity::STAGES, opp_create.dig(:properties, :stage, :enum)
    assert_equal Employment::OutreachOpportunity::SOURCES, opp_create.dig(:properties, :source, :enum)
    assert_includes opp_create[:required], "role_title"
    stage_enum = opp_create.dig(:properties, :stage, :enum)
    assert_includes stage_enum, "lead"
    assert_includes stage_enum, "converted"
    assert_operator stage_enum.index("lead"), :<, stage_enum.index("inbound_new")

    set_stage = Circles::Mcp::EmploymentWriteTools::OutreachOpportunitySetStage.input_schema.to_h
    assert_equal Employment::OutreachOpportunity::STAGES, set_stage.dig(:properties, :stage, :enum)
    assert_includes set_stage.dig(:properties, :stage, :enum), "converted"
  end

  test "apply_log_create and update_status via services" do
    created = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogCreate,
      company_name: "WriteCo", role_title: "SSE", ats_provider: "other",
      resume_variant: "swe", status: "saved", jd_url: "https://example.com/jobs/writeco"
    )
    assert_equal "WriteCo", created["company_name"]
    assert_nil created["outreach_opportunity_id"]
    assert Employment::Application.exists?(created["id"])

    contact = Employment::OutreachContact.create!(
      full_name: "Write Link", email: "write-link@ex.example",
      contact_kind: "recruiter", company_name: "WriteCo"
    )
    opp = Employment::OutreachOpportunity.create!(
      company_name: "WriteCo", role_title: "SSE",
      source: "manual", primary_contact: contact
    )

    updated = call_json(
      Circles::Mcp::EmploymentWriteTools::ApplyLogUpdateStatus,
      id: created["id"], status: "applied", next_action: "Follow up",
      outreach_opportunity_id: opp.id
    )
    assert_equal "applied", updated["status"]
    assert_equal "Follow up", updated["next_action"]
    assert_equal opp.id, updated["outreach_opportunity_id"]
  end

  test "apply_log_create validation error returns isError" do
    err = Circles::Mcp::EmploymentWriteTools::ApplyLogCreate.call(
      company_name: "", role_title: "", ats_provider: "other",
      resume_variant: "swe", server_context: {}
    )
    assert err.error?
    assert_equal 0, Employment::Application.where(company_name: "").count
  end

  test "outreach contact opportunity stage touch reminder flow" do
    contact = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachContactCreate,
      full_name: "Pat Lee", email: "pat-m3@corp.example",
      contact_kind: "hiring_manager", company_name: "Corp",
      notes: "Warm intro from peer"
    )
    assert_equal "Warm intro from peer", contact["notes"]

    updated = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachContactUpdate,
      id: contact["id"], notes: "Updated note", company_name: "Corp Ltd"
    )
    assert_equal "Updated note", updated["notes"]
    assert_equal "Corp Ltd", updated["company_name"]

    blank_email = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachContactCreate,
      full_name: "LI Only", contact_kind: "recruiter", company_name: "StaffCo",
      linkedin_url: "https://www.linkedin.com/in/li-only"
    )
    assert_nil blank_email["email"]

    opp = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachOpportunityCreate,
      company_name: "Corp", role_title: "FDE", primary_contact_id: contact["id"]
    )
    assert_equal "inbound_new", opp["stage"]
    assert_equal "manual", opp["source"]

    staged = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachOpportunitySetStage,
      id: opp["id"], stage: "conversing"
    )
    assert_equal "conversing", staged["stage"]

    touch = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachTouchLog,
      opportunity_id: opp["id"], touch_type: "email_sent",
      notes: "Intro note", contact_id: contact["id"]
    )
    assert_equal "email_sent", touch["touch_type"]

    due = 2.days.from_now.change(usec: 0)
    reminder = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachReminderCreate,
      opportunity_id: opp["id"], due_at: due.iso8601, notes: "Ping if quiet",
      contact_id: contact["id"]
    )
    assert_equal "pending", reminder["status"]
    assert_equal due.iso8601, Time.zone.parse(reminder["due_at"].to_s).change(usec: 0).iso8601

    later = 5.days.from_now.change(usec: 0)
    snoozed = call_json(
      Circles::Mcp::EmploymentWriteTools::OutreachReminderSnooze,
      id: reminder["id"], due_at: later.iso8601
    )
    assert_equal "snoozed", snoozed["status"]

    blank = Circles::Mcp::EmploymentWriteTools::OutreachReminderCreate.call(
      opportunity_id: opp["id"], due_at: "", server_context: {}
    )
    assert blank.error?

    done = call_json(Circles::Mcp::EmploymentWriteTools::OutreachReminderComplete, id: reminder["id"])
    assert_equal "done", done["status"]
    assert done["completed_at"].present?
  end

  test "pipeline_update_status and invalid status" do
    body = call_json(
      Circles::Mcp::EmploymentWriteTools::PipelineUpdateStatus,
      job_id: @job.id, status: "interested"
    )
    assert_equal "interested", body["status"]

    err = Circles::Mcp::EmploymentWriteTools::PipelineUpdateStatus.call(
      job_id: @job.id, status: "nope", server_context: {}
    )
    assert err.error?
  end

  test "no delete tools registered" do
    refute Circles::Mcp.tools.map(&:name_value).any? { |n| n.include?("delete") }
  end

  private

  def call_json(tool, **args)
    response = tool.call(**args, server_context: {})
    refute response.error?, -> { response.content.inspect }
    JSON.parse(response.content.first[:text] || response.content.first["text"])
  end
end
