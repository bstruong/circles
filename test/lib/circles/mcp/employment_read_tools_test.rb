# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::EmploymentReadToolsTest < ActiveSupport::TestCase
  setup do
    @resume = Employment::Document.create!(
      kind: "resume", label: "MCP Resume",
      fingerprint: SecureRandom.hex(32), source: "upload"
    )
    @app = Employment::Application.create!(
      company_name: "Acme Labs", role_title: "Staff Engineer",
      status: "applied", ats_provider: "ashby", resume_document: @resume,
      jd_url: "https://example.com/jobs/acme-labs-read"
    )
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex-mcp@agency.example",
      contact_kind: "recruiter", company_name: "Agency X",
      notes: "Prefers afternoon calls"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme Labs", role_title: "Staff Engineer",
      stage: "screening", source: "manual", primary_contact: @contact,
      location: "SF Bay", salary_note: "$250k+", notes: "Long notes " + ("x" * 220)
    )
    @reminder = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Follow up", due_at: 24.hours.from_now, status: "pending"
    )
    @board = Employment::AtsBoard.create!(name: "GH", ats: "greenhouse")
    @job = Employment::Job.create!(
      ats_board: @board, external_id: "gh-1", title: "Platform Eng",
      status: "interested", label: "strong"
    )
  end

  test "tools catalog includes all employment read names" do
    names = Circles::Mcp.tools.map(&:name_value)
    %w[
      employment.apply_log_list employment.apply_log_get employment.apply_log_summary
      employment.outreach_contacts_list employment.outreach_contact_get
      employment.lead_list employment.lead_get
      employment.outreach_opportunities_list employment.outreach_opportunity_get
      employment.outreach_reminders_due
      employment.commitments_list employment.commitment_get employment.commitments_overdue
      employment.board_jobs_list employment.board_jobs_get
      employment.pipeline_list employment.pipeline_get
    ].each { |n| assert_includes names, n }
  end

  test "commitments_overdue returns days_overdue and nudges contact-owned once" do
    travel_to Time.zone.parse("2026-12-10 12:00:00") do
      cmt = Employment::Commitment.create!(
        opportunity: @opp, contact: @contact, owner_kind: "contact",
        description: "Intro", due_at: 3.days.ago
      )
      body = call_json(Circles::Mcp::EmploymentReadTools::CommitmentsOverdue)
      row = body["commitments"].find { |r| r["id"] == cmt.id }
      assert_equal 3, row["days_overdue"]
      assert_equal "Acme Labs", row["company_name"]
      assert_equal 1, @opp.reminders.pending_or_snoozed.where(source_commitment_id: cmt.id).count
      call_json(Circles::Mcp::EmploymentReadTools::CommitmentsOverdue)
      assert_equal 1, @opp.reminders.pending_or_snoozed.where(source_commitment_id: cmt.id).count
    end
  end


  test "commitments_list defaults open; commitment_get not-found isError" do
    cmt = Employment::Commitment.create!(
      opportunity: @opp, owner_kind: "self", description: "Intro", due_at: 1.day.from_now
    )
    body = call_json(Circles::Mcp::EmploymentReadTools::CommitmentsList, opportunity_id: @opp.id)
    assert body["commitments"].any? { |r| r["id"] == cmt.id }
    assert body["commitments"].all? { |r| r["status"] == "open" }
    err = Circles::Mcp::EmploymentReadTools::CommitmentGet.call(id: SecureRandom.uuid, server_context: {})
    assert err.error?
  end


  test "apply_log_list filters by q and status" do
    body = call_json(Circles::Mcp::EmploymentReadTools::ApplyLogList, status: "applied", q: "Acme")
    assert_equal 1, body["applications"].size
    row = body["applications"].first
    assert_equal @app.id, row["id"]
    assert_equal @app.jd_url, row["jd_url"]
    assert_nil row["source"]
    assert_nil row["resume_variant"]
    assert_nil body["next_cursor"]
  end

  test "apply_log_list keyset pages via next_cursor" do
    3.times do |i|
      Employment::Application.create!(
        company_name: "PageCo#{i}", role_title: "E", status: "saved", ats_provider: "other",
        resume_document: @resume, jd_url: "https://example.com/jobs/page-#{i}",
        updated_at: (3 - i).hours.ago
      )
    end
    first = call_json(Circles::Mcp::EmploymentReadTools::ApplyLogList, q: "PageCo", limit: 2)
    assert_equal 2, first["applications"].size
    assert first["next_cursor"].present?
    assert_equal "updated_at", first["sort_by"]
    second = call_json(Circles::Mcp::EmploymentReadTools::ApplyLogList, q: "PageCo", limit: 2, cursor: first["next_cursor"])
    assert_equal 1, second["applications"].size
    ids = first["applications"].map { |r| r["id"] } + second["applications"].map { |r| r["id"] }
    assert_equal 3, ids.uniq.size
  end

  test "apply_log_list date filters use Pacific day bounds for created_*" do
    travel_to Time.find_zone!("America/Los_Angeles").local(2026, 12, 13, 10, 0, 0) do
      today = Employment::Application.create!(
        company_name: "TodayCo", role_title: "E", status: "applied", ats_provider: "other",
        resume_document: @resume, jd_url: "https://example.com/jobs/today-co",
        applied_on: Date.new(2026, 12, 13)
      )
      body = call_json(
        Circles::Mcp::EmploymentReadTools::ApplyLogList,
        created_after: "2026-12-13", created_before: "2026-12-13", q: "TodayCo"
      )
      assert_equal [ today.id ], body["applications"].map { |r| r["id"] }
    end
  end

  test "apply_log_summary totals by status day source and ats" do
    travel_to Time.find_zone!("America/Los_Angeles").local(2026, 12, 13, 10, 0, 0) do
      Employment::Application.create!(
        company_name: "SumCo", role_title: "E", status: "applied", ats_provider: "ashby",
        resume_document: @resume, jd_url: "https://example.com/jobs/sum-co",
        source: "manual", applied_on: Date.new(2026, 12, 13)
      )
      body = call_json(
        Circles::Mcp::EmploymentReadTools::ApplyLogSummary,
        created_after: "2026-12-13", created_before: "2026-12-13", q: "SumCo"
      )
      assert_equal 1, body["total"]
      assert_equal 1, body["by_status"]["applied"]
      assert_equal 1, body["by_source"]["manual"]
      assert_equal 1, body["by_ats_provider"]["ashby"]
      assert_equal "applied_on", body["group_by_day_field"]
      assert body["by_day"].any? { |row| row["day"] == "2026-12-13" && row["count"] == 1 }
    end
  end

  test "apply_log_list exact filters source ats_provider resume_variant jd_url" do
    keyed = Employment::Document.create!(
      kind: "resume", label: "Keyed", catalog_key: "resume-mcp-a",
      fingerprint: SecureRandom.hex(32), source: "upload"
    )
    hit = Employment::Application.create!(
      company_name: "FilterCo", role_title: "E", status: "applied", ats_provider: "lever",
      resume_document: keyed, jd_url: "https://example.com/jobs/filter-hit",
      source: "assist"
    )
    Employment::Application.create!(
      company_name: "FilterCo", role_title: "E", status: "applied", ats_provider: "ashby",
      resume_document: @resume, jd_url: "https://example.com/jobs/filter-miss",
      source: "manual"
    )
    body = call_json(
      Circles::Mcp::EmploymentReadTools::ApplyLogList,
      q: "FilterCo", source: "assist", ats_provider: "lever",
      resume_variant: "resume-mcp-a", jd_url: hit.jd_url
    )
    assert_equal [ hit.id ], body["applications"].map { |r| r["id"] }
    empty = call_json(
      Circles::Mcp::EmploymentReadTools::ApplyLogList,
      q: "FilterCo", resume_variant: "missing-key"
    )
    assert_equal [], empty["applications"]
  end

  test "apply_log_list unknown args are isError not Internal error" do
    %i[page offset company_name query].each do |bad|
      resp = Circles::Mcp::EmploymentReadTools::ApplyLogList.call(
        bad => 1, server_context: {}
      )
      assert resp.error?, "expected isError for #{bad}"
      text = resp.content.first[:text] || resp.content.first["text"]
      assert_match(/Unknown argument/, text)
      assert_match(/\b#{bad}\b/, text)
      refute_match(/Internal error/i, text)
    end
  end

  test "apply_log_list schema rejects additional properties" do
    schema = Circles::Mcp::EmploymentReadTools::ApplyLogList.input_schema.to_h
    assert_equal false, schema[:additionalProperties]
  end

  test "apply_log_get returns detail and not-found error" do
    body = call_json(Circles::Mcp::EmploymentReadTools::ApplyLogGet, id: @app.id)
    assert_equal "Acme Labs", body["company_name"]
    assert body.key?("notes")

    err = Circles::Mcp::EmploymentReadTools::ApplyLogGet.call(id: SecureRandom.uuid, server_context: {})
    assert err.error?
  end

  test "outreach_contact_get includes open opportunity ids and notes" do
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachContactGet, id: @contact.id)
    assert_includes body["open_opportunity_ids"], @opp.id
    assert_equal "Prefers afternoon calls", body["notes"]
  end

  test "read schemas advertise contact_kind and stage enums" do
    contacts = Circles::Mcp::EmploymentReadTools::OutreachContactsList.input_schema.to_h
    assert_equal Employment::OutreachContact::KINDS, contacts.dig(:properties, :contact_kind, :enum)

    opps = Circles::Mcp::EmploymentReadTools::OutreachOpportunitiesList.input_schema.to_h
    assert_equal Employment::OutreachOpportunity::STAGES, opps.dig(:properties, :stage, :enum)
  end

  test "outreach_opportunities_list defaults to open_only and includes notes location salary" do
    Employment::OutreachOpportunity.create!(
      company_name: "ClosedCo", role_title: "X", stage: "closed_no_fit",
      source: "manual", primary_contact: @contact, closed_at: Time.current
    )
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachOpportunitiesList)
    ids = body["opportunities"].map { |o| o["id"] }
    assert_includes ids, @opp.id
    assert_equal 1, ids.size

    row = body["opportunities"].first
    assert_equal "SF Bay", row["location"]
    assert_equal "$250k+", row["salary_note"]
    assert row["notes"].start_with?("Long notes ")
    assert_operator row["notes"].length, :<=, 201
    assert_includes row["notes"], "…"
    assert_equal true, row["notes_truncated"]
    assert_operator row["notes_length"], :>, 200
    assert_equal "Alex Kim", row["primary_contact_name"]
    assert_equal 0, row["touch_count"]
  end

  test "outreach_opportunities_list includes touch_count and truncation metadata" do
    2.times do |i|
      Employment::OutreachTouch.create!(
        opportunity: @opp, touch_type: "email_sent",
        notes: "Touch #{i}", touched_at: Time.current, contact: @contact
      )
    end
    short = Employment::OutreachOpportunity.create!(
      company_name: "ShortNotes", role_title: "X", stage: "inbound_new",
      source: "manual", primary_contact: @contact, notes: "tiny"
    )

    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachOpportunitiesList)
    by_id = body["opportunities"].index_by { |o| o["id"] }

    long_row = by_id.fetch(@opp.id)
    assert_equal 2, long_row["touch_count"]
    assert_equal true, long_row["notes_truncated"]
    assert_equal @opp.notes.length, long_row["notes_length"]
    assert_equal "Alex Kim", long_row["primary_contact_name"]

    short_row = by_id.fetch(short.id)
    assert_equal false, short_row["notes_truncated"]
    assert_equal 4, short_row["notes_length"]
    assert_equal "tiny", short_row["notes"]
    assert_equal 0, short_row["touch_count"]
  end

  test "outreach_opportunity_get detail has full notes and enrichment fields" do
    Employment::OutreachTouch.create!(
      opportunity: @opp, touch_type: "email_received",
      notes: "Intro", touched_at: Time.current, contact: @contact
    )
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachOpportunityGet, id: @opp.id)
    assert_equal false, body["notes_truncated"]
    assert_equal @opp.notes, body["notes"]
    assert_equal @opp.notes.length, body["notes_length"]
    assert_equal 1, body["touch_count"]
    assert_equal "Alex Kim", body["primary_contact_name"]
  end

  test "outreach_opportunity_get includes touches and reminders" do
    Employment::OutreachTouch.create!(
      opportunity: @opp, touch_type: "email_received",
      notes: "Intro", touched_at: Time.current, contact: @contact
    )
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachOpportunityGet, id: @opp.id)
    assert_equal 1, body["touches"].size
    assert_equal 1, body["reminders"].size
  end

  test "outreach_opportunity_get dual-accepts opportunity_id" do
    schema = Circles::Mcp::EmploymentReadTools::OutreachOpportunityGet.input_schema.to_h
    assert schema.dig(:properties, :id) && schema.dig(:properties, :opportunity_id)
    refute_includes(schema[:required] || [], "id")

    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachOpportunityGet, opportunity_id: @opp.id)
    assert_equal @opp.id, body["id"]

    resp = Circles::Mcp::EmploymentReadTools::OutreachOpportunityGet.call(server_context: {})
    assert resp.error?
    text = resp.content.first[:text] || resp.content.first["text"]
    assert_match(/opportunity_id/i, text)
    assert_match(/\bid\b/i, text)
  end

  test "outreach_reminders_due returns pending within horizon" do
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachRemindersDue, within_hours: 72)
    assert_equal @reminder.id, body["reminders"].first["id"]
    assert_equal false, body["overdue_only"]
    assert_equal 72, body["within_hours"]
  end

  test "outreach_reminders_due schema and description cover overdue_only" do
    schema = Circles::Mcp::EmploymentReadTools::OutreachRemindersDue.input_schema.to_h
    overdue = schema.dig(:properties, :overdue_only) || schema.dig("properties", "overdue_only")
    assert overdue, "schema must advertise overdue_only"
    assert_equal "boolean", overdue[:type] || overdue["type"]

    desc = Circles::Mcp::EmploymentReadTools::OutreachRemindersDue.description_value.to_s
    assert_match(/overdue/i, desc)
    assert_match(/overdue_only/i, desc)
    assert_match(/due_at/i, desc)
  end

  test "outreach_reminders_due overdue_only returns only past-due rows" do
    overdue = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Overdue ping", due_at: 2.hours.ago, status: "pending"
    )
    future = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Soon", due_at: 12.hours.from_now, status: "pending"
    )
    completed = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Done", due_at: 3.hours.ago, status: "done",
      completed_at: Time.current
    )

    body = call_json(
      Circles::Mcp::EmploymentReadTools::OutreachRemindersDue,
      overdue_only: true,
      within_hours: 72
    )

    assert_equal true, body["overdue_only"]
    ids = body["reminders"].map { |r| r["id"] }
    assert_includes ids, overdue.id
    refute_includes ids, future.id
    refute_includes ids, @reminder.id
    refute_includes ids, completed.id
    body["reminders"].each do |row|
      assert_operator Time.zone.parse(row["due_at"].to_s), :<=, Time.current
      assert_includes %w[pending snoozed], row["status"]
    end
  end

  test "outreach_reminders_due default horizon still includes overdue" do
    overdue = Employment::OutreachReminder.create!(
      opportunity: @opp, title: "Old", due_at: 48.hours.ago, status: "pending"
    )
    body = call_json(Circles::Mcp::EmploymentReadTools::OutreachRemindersDue, within_hours: 72)
    ids = body["reminders"].map { |r| r["id"] }
    assert_includes ids, overdue.id
    assert_includes ids, @reminder.id
    assert_equal false, body["overdue_only"]
  end

  test "pipeline list and get" do
    list = call_json(Circles::Mcp::EmploymentReadTools::PipelineList, label: "strong")
    assert_equal @job.id, list["jobs"].first["id"]

    detail = call_json(Circles::Mcp::EmploymentReadTools::PipelineGet, id: @job.id)
    assert_equal "Platform Eng", detail["title"]
    assert detail.key?("description")
  end

  test "pipeline tool descriptions distinguish board jobs from apply log and outreach" do
    [ Circles::Mcp::EmploymentReadTools::PipelineList,
      Circles::Mcp::EmploymentReadTools::PipelineGet ].each do |tool|
      desc = tool.description_value.to_s
      assert_match(/board/i, desc)
      assert_match(/Employment::Job|jobs table/i, desc)
      assert_match(/not .*apply log/i, desc)
      assert_match(/outreach/i, desc)
    end
    empty = call_json(Circles::Mcp::EmploymentReadTools::PipelineList, status: "no_such_status_zzz")
    assert_equal [], empty["jobs"]
  end

  test "board_jobs_* are primary; pipeline_* aliases stay with deprecation text" do
    by_name = Circles::Mcp.tools.index_by(&:name_value)
    %w[employment.board_jobs_list employment.board_jobs_get].each do |n|
      assert by_name[n], "missing primary #{n}"
      desc = by_name[n].description_value.to_s
      assert_match(/board/i, desc)
      assert_match(/Employment::Job|jobs table/i, desc)
      refute_match(/\bdeprecated\b/i, desc)
    end
    %w[employment.pipeline_list employment.pipeline_get].each do |n|
      assert by_name[n], "missing alias #{n}"
      desc = by_name[n].description_value.to_s
      assert_match(/deprecated/i, desc)
      assert_match(/board_jobs/, desc)
    end
    primary = by_name.fetch("employment.board_jobs_list")
    empty = call_json(primary, status: "no_such_status_zzz")
    assert_equal [], empty["jobs"]
    alias_list = call_json(by_name.fetch("employment.pipeline_list"), label: "strong")
    assert_equal @job.id, alias_list["jobs"].first["id"]
  end

  test "lead_* are primary; outreach_opportunity_* aliases stay with deprecation text" do
    by_name = Circles::Mcp.tools.index_by(&:name_value)
    %w[employment.lead_list employment.lead_get].each do |n|
      refute_match(/\bdeprecated\b/i, by_name.fetch(n).description_value.to_s)
      assert_match(/\blead/i, by_name.fetch(n).description_value.to_s)
    end
    assert_match(/deprecated.*lead_list/i, by_name.fetch("employment.outreach_opportunities_list").description_value.to_s)
    assert_match(/deprecated.*lead_get/i, by_name.fetch("employment.outreach_opportunity_get").description_value.to_s)
    assert_equal @opp.id, call_json(by_name.fetch("employment.lead_list"), open_only: true)["opportunities"].first["id"]
    assert_equal @opp.id, call_json(by_name.fetch("employment.outreach_opportunities_list"), open_only: true)["opportunities"].first["id"]
  end

  private

  def call_json(tool, **args)
    response = tool.call(**args, server_context: {})
    refute response.error?, -> { response.content.inspect }
    JSON.parse(response.content.first[:text] || response.content.first["text"])
  end
end
