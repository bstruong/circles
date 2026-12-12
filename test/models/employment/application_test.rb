# frozen_string_literal: true

require "test_helper"

class Employment::ApplicationTest < ActiveSupport::TestCase
  setup do
    @resume = Employment::Document.create!(
      kind: "resume",
      label: "Test Resume",
      fingerprint: SecureRandom.hex(32),
      source: "upload"
    )
  end

  def uniq_url(tag) = "https://example.com/jobs/#{tag}-#{SecureRandom.hex(4)}"

  test "requires company role provider jd_url and defaults status to saved" do
    app = Employment::Application.new
    assert_not app.valid?
    assert_includes app.errors[:company_name], "can't be blank"
    assert_includes app.errors[:role_title], "can't be blank"
    assert_includes app.errors[:ats_provider], "can't be blank"
    assert_includes app.errors[:jd_url], "can't be blank"

    app.company_name = "Linq"
    app.role_title = "Forward Deployed Engineer"
    app.ats_provider = "ashby"
    app.jd_url = uniq_url("linq")
    app.resume_document = @resume
    assert app.valid?
    assert_equal "saved", app.status
  end

  test "rejects unknown status and provider" do
    app = Employment::Application.new(
      company_name: "Acme",
      role_title: "SE",
      status: "inbox",
      ats_provider: "workday",
      jd_url: "not-a-url",
      resume_document: @resume
    )
    assert_not app.valid?
    assert_includes app.errors[:status], "is not included in the list"
    assert_includes app.errors[:ats_provider], "is not included in the list"
    assert_includes app.errors[:jd_url], "must be http(s)"
  end

  test "outreach_opportunity is optional" do
    app = Employment::Application.new(
      company_name: "Acme", role_title: "SE", ats_provider: "other",
      jd_url: uniq_url("opt-link"), resume_document: @resume
    )
    assert app.valid?
    assert_nil app.outreach_opportunity_id
  end

  test "blank ats_provider from select is invalid" do
    app = Employment::Application.new(
      company_name: "Splash",
      role_title: "SSE",
      ats_provider: "",
      jd_url: "https://example.com/jobs/splash-blank-provider",
      resume_document: @resume
    )
    assert_not app.valid?
    assert_includes app.errors[:ats_provider], "can't be blank"
  end

  test "jd_url must be unique" do
    url = uniq_url("dup")
    Employment::Application.create!(company_name: "A", role_title: "R", status: "saved",
      ats_provider: "other", jd_url: url, resume_document: @resume)
    dup = Employment::Application.new(company_name: "B", role_title: "R", status: "saved",
      ats_provider: "other", jd_url: url, resume_document: @resume)
    assert_not dup.valid?
    assert_includes dup.errors[:jd_url], "has already been taken"
  end

  test "active and applied_or_beyond scopes" do
    saved = Employment::Application.create!(company_name: "A", role_title: "R", status: "saved", ats_provider: "other", jd_url: "https://example.com/jobs/scope-a", resume_document: @resume)
    applied = Employment::Application.create!(company_name: "B", role_title: "R", status: "applied", ats_provider: "ashby", jd_url: "https://example.com/jobs/scope-b", resume_document: @resume)
    ghosted = Employment::Application.create!(company_name: "C", role_title: "R", status: "ghosted", ats_provider: "lever", jd_url: "https://example.com/jobs/scope-c", resume_document: @resume)

    assert_includes Employment::Application.active, saved
    assert_includes Employment::Application.active, applied
    assert_not_includes Employment::Application.active, ghosted
    assert_includes Employment::Application.applied_or_beyond, applied
    assert_not_includes Employment::Application.applied_or_beyond, saved
  end

  test "schema enforces NOT NULL jd_url and full unique index" do
    assert_equal false, Employment::Application.columns_hash.fetch("jd_url").null
    jd = ActiveRecord::Base.connection.indexes(:employment_applications)
      .find { |i| i.name == "index_employment_applications_on_jd_url" }
    assert jd&.unique
    assert_nil jd.where
  end
end
