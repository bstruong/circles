# frozen_string_literal: true

require "test_helper"

class Employment::ConvertApplicationToInterviewProcessTest < ActiveSupport::TestCase
  setup do
    @template = Employment::SeedDefaultStageTemplate.new.call
    @resume = Employment::Document.create!(
      kind: "resume", label: "R", fingerprint: SecureRandom.hex(32), source: "upload"
    )
    @board = Employment::AtsBoard.create!(name: "GH", ats: "greenhouse")
    @job = Employment::Job.create!(
      ats_board: @board, external_id: "gh-conv-1", title: "Platform Eng",
      status: "interested", label: "strong"
    )
    @app = Employment::Application.create!(
      company_name: "Acme", role_title: "SE", ats_provider: "other",
      status: "applied", resume_document: @resume, job: @job,
      jd_url: "https://example.com/jobs/acme-convert",
      next_action: "Follow up", next_action_at: 2.days.from_now
    )
  end

  test "creates process from application with template stages and clears follow-up" do
    freeze_time do
      result = Employment::ConvertApplicationToInterviewProcess.new.call(@app)
      assert result.ok?, result.error
      process = result.process
      assert_equal @app.id, process.source_application_id
      assert_nil process.source_lead_id
      assert_equal "Acme", process.company_name
      assert_equal "SE", process.role_title
      assert_equal "active", process.status
      assert_equal @template.id, process.stage_template_id
      assert_equal @job.id, process.board_job_id
      assert_equal Time.current, process.converted_at
      assert_equal %w[phone_screen technical onsite manager], process.stages.map(&:stage_kind)
      assert_equal [ 1, 2, 3, 4 ], process.stages.map(&:position)
      assert_equal @template.steps.map(&:default_label), process.stages.map(&:label)
      assert process.stages.all? { |s| s.status == "planned" }

      @app.reload
      assert_equal "interview", @app.status
      assert_nil @app.next_action
      assert_nil @app.next_action_at
    end
  end

  test "leaves board_job_id nil when application has no job" do
    @app.update!(job: nil)
    result = Employment::ConvertApplicationToInterviewProcess.new.call(@app)
    assert result.ok?, result.error
    assert_nil result.process.board_job_id
  end

  test "rejects when a process already exists for the application" do
    first = Employment::ConvertApplicationToInterviewProcess.new.call(@app)
    assert first.ok?, first.error
    second = Employment::ConvertApplicationToInterviewProcess.new.call(@app.reload)
    assert_not second.ok?
    assert_includes second.error, "already"
    assert_equal 1, Employment::InterviewProcess.where(source_application_id: @app.id).count
  end

  test "fails loudly when no default stage template exists" do
    Employment::StageTemplateStep.where(stage_template_id: @template.id).delete_all
    Employment::StageTemplate.where(id: @template.id).delete_all
    result = Employment::ConvertApplicationToInterviewProcess.new.call(@app)
    assert_not result.ok?
    assert_includes result.error.downcase, "default"
    assert_equal 0, Employment::InterviewProcess.where(source_application_id: @app.id).count
    assert_equal "applied", @app.reload.status
  end
end
