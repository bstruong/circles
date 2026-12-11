# frozen_string_literal: true

require "test_helper"

# Red tests for Ticket 1 — Employment::BulkCreateApplications (Grok hybrid trial).
# Implementation must live in app/services/employment/bulk_create_applications.rb only.
class Employment::BulkCreateApplicationsTest < ActiveSupport::TestCase
  setup { Employment::SeedCatalogDocuments.new.call }

  def bulk(**kwargs) = Employment::BulkCreateApplications.new.call(**kwargs)

  def item(**overrides)
    {
      company_name: "BulkCo", role_title: "SSE", ats_provider: "other",
      resume_variant: "swe", status: "saved",
      jd_url: "https://example.com/jobs/bulk-#{SecureRandom.hex(4)}"
    }.merge(overrides)
  end

  test "creates multiple valid applications" do
    result = bulk(applications: [
      item(company_name: "BulkCoA"),
      item(company_name: "BulkCoB", resume_variant: "fde", ats_provider: "ashby",
           jd_url: "https://jobs.ashbyhq.com/bulkcob/1")
    ])
    assert result.ok?, result.error
    assert_equal 2, result.created.size
    assert_empty result.errors
    assert_nil result.error
    assert result.created.all? { |a| a.last_touched_at.present? }
    assert_equal 2, Employment::Application.where(company_name: %w[BulkCoA BulkCoB]).count
  end

  test "partial failure keeps valid rows and indexes errors" do
    assert_difference -> { Employment::Application.where(company_name: "BulkOk").count }, 1 do
      result = bulk(applications: [ item(company_name: ""), item(company_name: "BulkOk") ])
      assert_not result.ok?
      assert_equal [ "BulkOk" ], result.created.map(&:company_name)
      assert_equal 0, result.errors.first[:index]
      assert result.errors.first[:error].present?
    end
  end

  test "empty or non-array applications is top-level error with zero creates" do
    assert_no_difference -> { Employment::Application.count } do
      empty = bulk(applications: [])
      assert_not empty.ok?
      assert_empty empty.created
      assert_match(/empty|required|blank/i, empty.error.to_s)

      bad = bulk(applications: "nope")
      assert_not bad.ok?
      assert_match(/array/i, bad.error.to_s)
    end
  end

  test "more than 25 items is top-level error with zero creates" do
    items = 26.times.map { |i| item(company_name: "Oversize#{i}") }
    assert_no_difference -> { Employment::Application.count } do
      result = bulk(applications: items)
      assert_not result.ok?
      assert_empty result.created
      assert_match(/25|limit|max/i, result.error.to_s)
    end
  end

  test "duplicate jd_url fails item with code without upsert" do
    prior = Employment::CreateApplication.new.call(**item(company_name: "Existing",
      jd_url: "https://example.com/jobs/dup-bulk"))
    assert prior.ok?, prior.error

    result = bulk(applications: [
      item(company_name: "DupAttempt", jd_url: "https://example.com/jobs/dup-bulk"),
      item(company_name: "FreshBulk", resume_variant: "fde", ats_provider: "ashby")
    ])
    assert_not result.ok?
    assert_equal [ "FreshBulk" ], result.created.map(&:company_name)
    assert_equal 0, result.errors.first[:index]
    assert_equal "duplicate_jd_url", result.errors.first[:code]
    assert_equal "Existing",
      Employment::Application.find_by!(jd_url: "https://example.com/jobs/dup-bulk").company_name
  end

  test "same-batch duplicate jd_url rejects whole batch before any writes" do
    url = "https://example.com/jobs/same-batch"
    assert_no_difference -> { Employment::Application.count } do
      result = bulk(applications: [
        item(company_name: "FirstUrl", jd_url: url),
        item(company_name: "SecondUrl", jd_url: url)
      ])
      assert_not result.ok?
      assert_empty result.created
      assert_empty result.errors
      assert_match(/duplicate|jd_url|batch/i, result.error.to_s)
    end
  end

  test "blank jd_url fails item with blank_jd_url code" do
    result = bulk(applications: [
      item(company_name: "BlankUrl", jd_url: "  "),
      item(company_name: "FreshOk")
    ])
    assert_not result.ok?
    assert_equal [ "FreshOk" ], result.created.map(&:company_name)
    assert_equal "blank_jd_url", result.errors.first[:code]
  end
end
