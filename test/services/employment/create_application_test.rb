# frozen_string_literal: true

require "test_helper"

class Employment::CreateApplicationTest < ActiveSupport::TestCase
  setup do
    Employment::SeedCatalogDocuments.new.call
  end

  test "creates saved application and sets last_touched_at" do
    result = Employment::CreateApplication.new.call(
      company_name: "Linq",
      role_title: "FDE",
      jd_url: "https://jobs.ashbyhq.com/linqapp/1",
      ats_provider: "ashby",
      resume_variant: "fde"
    )
    assert result.ok?, result.error
    assert_equal "saved", result.application.status
    assert_equal "ashby", result.application.ats_provider
    assert_equal "fde", result.application.resume_document.catalog_key
    assert_not_nil result.application.last_touched_at
  end

  test "missing jd_url fails with field error" do
    result = Employment::CreateApplication.new.call(
      company_name: "NoUrl", role_title: "SSE", ats_provider: "other", resume_variant: "swe"
    )
    assert_not result.ok?
    assert_includes result.application.errors[:jd_url], "can't be blank"
  end

  test "defaults next_action and next_action_at from profile days" do
    freeze_time do
      result = Employment::CreateApplication.new.call(
        company_name: "FollowCo",
        role_title: "SSE",
        ats_provider: "other",
        resume_variant: "swe",
        jd_url: "https://example.com/jobs/followco"
      )
      assert result.ok?, result.error
      assert_equal "Follow up", result.application.next_action
      assert_equal 7.days.from_now, result.application.next_action_at
    end
  end

  test "preserves caller-supplied next_action fields" do
    due = 3.days.from_now.change(usec: 0)
    result = Employment::CreateApplication.new.call(
      company_name: "CustomFollow",
      role_title: "SSE",
      ats_provider: "other",
      resume_variant: "swe",
      jd_url: "https://example.com/jobs/custom-follow",
      next_action: "Wait for reply",
      next_action_at: due
    )
    assert result.ok?, result.error
    assert_equal "Wait for reply", result.application.next_action
    assert_equal due, result.application.next_action_at.change(usec: 0)
  end

  test "links optional outreach_opportunity_id" do
    contact = Employment::OutreachContact.create!(
      full_name: "Link Contact", email: "link-app@ex.example",
      contact_kind: "recruiter", company_name: "LinkCo"
    )
    opp = Employment::OutreachOpportunity.create!(
      company_name: "LinkCo", role_title: "SSE",
      source: "manual", primary_contact: contact
    )
    result = Employment::CreateApplication.new.call(
      company_name: "LinkCo",
      role_title: "SSE",
      ats_provider: "other",
      resume_variant: "swe",
      jd_url: "https://example.com/jobs/link-opp",
      outreach_opportunity_id: opp.id
    )
    assert result.ok?, result.error
    assert_equal opp.id, result.application.outreach_opportunity_id
  end

  test "sets applied_on when status is applied" do
    result = Employment::CreateApplication.new.call(
      company_name: "Linq",
      role_title: "FDE",
      status: "applied",
      ats_provider: "ashby",
      resume_variant: "fde",
      jd_url: "https://example.com/jobs/linq-applied"
    )
    assert result.ok?, result.error
    assert_equal Date.current, result.application.applied_on
  end

  test "blank ats_provider fails with field error" do
    result = Employment::CreateApplication.new.call(
      company_name: "Splash",
      role_title: "Senior Software Engineer",
      jd_url: "https://example.com/jobs/splash",
      status: "saved",
      ats_provider: "",
      resume_variant: "swe",
      cover_variant: ""
    )
    assert_not result.ok?
    assert_includes result.application.errors[:ats_provider], "can't be blank"
  end

  test "missing resume_variant fails with field error retained for form" do
    result = Employment::CreateApplication.new.call(
      company_name: "Splash",
      role_title: "SSE",
      status: "saved",
      ats_provider: "other",
      resume_variant: "",
      jd_url: "https://example.com/jobs/splash-resume"
    )
    assert_not result.ok?
    assert_includes result.application.errors[:resume_variant], "can't be blank"
    assert_equal "", result.application.resume_variant
  end
end
