# frozen_string_literal: true

require "test_helper"

class Employment::ConvertLeadToInterviewProcessTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Pat", email: "pat-cvt@c.example",
      contact_kind: "recruiter", company_name: "Acme"
    )
    @lead = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email",
      stage: "conversing", primary_contact: @contact
    )
    @template = Employment::SeedDefaultStageTemplate.new.call
  end

  test "creates process from lead, copies template stages, converts and cancels open reminders" do
    pending = Employment::OutreachReminder.create!(
      opportunity: @lead, title: "Ping", due_at: 1.day.from_now, status: "pending"
    )
    snoozed = Employment::OutreachReminder.create!(
      opportunity: @lead, title: "Later", due_at: 2.days.from_now,
      status: "snoozed", snooze_until: 3.days.from_now
    )
    done = Employment::OutreachReminder.create!(
      opportunity: @lead, title: "Old", due_at: 1.day.ago,
      status: "done", completed_at: Time.current
    )
    Employment::SyncOpportunityNextReminder.new.call(@lead)

    result = nil
    assert_difference -> { Employment::InterviewProcess.count }, 1 do
      assert_difference -> { Employment::InterviewStage.count }, @template.steps.size do
        result = Employment::ConvertLeadToInterviewProcess.new.call(@lead)
      end
    end

    assert result.ok?, result.error
    process = result.process
    assert_equal @lead.id, process.source_lead_id
    assert_nil process.source_application_id
    assert_equal @template.id, process.stage_template_id
    assert_equal "Acme", process.company_name
    assert_equal "SE", process.role_title
    assert_equal "active", process.status
    assert process.converted_at.present?
    assert_equal @template.steps.map(&:stage_kind), process.stages.map(&:stage_kind)
    assert_equal @template.steps.map(&:default_label), process.stages.map(&:label)
    assert_equal @template.steps.map(&:position), process.stages.map(&:position)
    assert process.stages.all? { |s| s.status == "planned" }

    @lead.reload
    assert_equal "converted", @lead.stage
    assert @lead.closed_at.present?
    assert_includes Employment::OutreachOpportunity::CLOSED, "converted"
    assert_not_includes Employment::OutreachOpportunity.open, @lead
    assert_equal "canceled", pending.reload.status
    assert_equal "canceled", snoozed.reload.status
    assert_equal "done", done.reload.status
    assert_nil @lead.next_reminder_at
    assert Employment::FollowUpCadence.stop?(@lead)
  end

  test "rejects when lead already converted; does not create a second process" do
    first = Employment::ConvertLeadToInterviewProcess.new.call(@lead)
    assert first.ok?, first.error

    assert_no_difference -> { Employment::InterviewProcess.count } do
      again = Employment::ConvertLeadToInterviewProcess.new.call(@lead.reload)
      assert_not again.ok?
      assert_match(/converted/i, again.error)
    end
  end

  test "rejects when a process already exists for the lead" do
    Employment::InterviewProcess.create!(
      company_name: "Acme", role_title: "SE", source_lead: @lead
    )
    result = Employment::ConvertLeadToInterviewProcess.new.call(@lead)
    assert_not result.ok?
    assert_match(/converted|exists/i, result.error)
  end
end
