# frozen_string_literal: true

require "test_helper"

class Employment::MarkAssistAppliedTest < ActiveSupport::TestCase
  test "creates applied row, sets resume document, dismisses assist" do
    assist = Employment::AtsAssist.create!(
      source_url: "https://jobs.ashbyhq.com/linqapp/role-1",
      canonical_url: "https://jobs.ashbyhq.com/linqapp/role-1",
      ats_provider: "ashby",
      company_name: "linqapp",
      role_title: "Forward Deployed Engineer",
      status: "ready",
      jd_text: "Ship agents."
    )
    result = Employment::MarkAssistApplied.new.call(assist, resume_variant: "fde")
    assert result.ok?
    assert_equal "applied", result.application.status
    assert_equal "fde", result.application.resume_document.catalog_key
    assert_match(/FDE/, result.application.resume_label)
    assert_nil result.application.attributes["resume_variant"]
    assert_not_nil assist.reload.dismissed_at
    assert_not_includes Employment::AtsAssist.in_queue, assist
  end

  test "rejects without resume and does not dismiss" do
    assist = Employment::AtsAssist.create!(
      source_url: "https://jobs.lever.co/a/b",
      ats_provider: "lever",
      role_title: "Intern",
      status: "ready",
      jd_text: "x"
    )
    result = Employment::MarkAssistApplied.new.call(assist, resume_variant: "")
    assert_not result.ok?
    assert_match(/resume/, result.error)
    assert_nil assist.reload.dismissed_at
  end

  test "rejects blank assist ats_provider" do
    assist = Employment::AtsAssist.create!(
      source_url: "https://jobs.ashbyhq.com/acme/blank-ats",
      role_title: "Intern",
      status: "ready",
      jd_text: "x"
    )
    result = Employment::MarkAssistApplied.new.call(assist, resume_variant: "swe")
    assert_not result.ok?
    assert_match(/ATS provider/i, result.error)
    assert_nil assist.reload.dismissed_at
  end

  test "upload resume upserts library document" do
    assist = Employment::AtsAssist.create!(
      source_url: "https://jobs.ashbyhq.com/acme/u1",
      ats_provider: "ashby",
      role_title: "Intern",
      status: "ready",
      jd_text: "x"
    )
    tmp = Tempfile.new([ "resume", ".pdf" ])
    tmp.write("%PDF-1.4 mark-applied")
    tmp.rewind
    file = Rack::Test::UploadedFile.new(tmp.path, "application/pdf")
    result = Employment::MarkAssistApplied.new.call(assist, resume_file: file)
    assert result.ok?
    assert result.application.resume_document.present?
    assert_equal "upload", result.application.resume_document.source
    assert result.application.resume_document.file.attached?
  ensure
    tmp&.close!
  end
end
