# frozen_string_literal: true

require "test_helper"

class Employment::BulkUpdateApplicationStatusesTest < ActiveSupport::TestCase
  setup do
    Employment::SeedCatalogDocuments.new.call
    @a = create_app!("BulkA")
    @b = create_app!("BulkB")
  end

  test "happy path updates two statuses" do
    result = Employment::BulkUpdateApplicationStatuses.new.call(
      updates: [
        { id: @a.id, status: "applied" },
        { "id" => @b.id, "status" => "interview" }
      ]
    )
    assert result.ok?
    assert_nil result.error
    assert_equal 2, result.updated.size
    assert_empty result.errors
    assert_equal "applied", @a.reload.status
    assert_equal "interview", @b.reload.status
  end

  test "partial failure keeps successes without top-level error" do
    result = Employment::BulkUpdateApplicationStatuses.new.call(
      updates: [
        { id: @a.id, status: "applied" },
        { id: SecureRandom.uuid, status: "applied" },
        { status: "applied" }
      ]
    )
    refute result.ok?
    assert_nil result.error
    assert_equal 1, result.updated.size
    assert_equal 2, result.errors.size
    codes = result.errors.map { |e| e[:code] || e["code"] }
    assert_includes codes, "not_found"
    assert_includes codes, "blank_id"
    assert_equal "applied", @a.reload.status
  end

  test "empty and oversize are top-level failures" do
    empty = Employment::BulkUpdateApplicationStatuses.new.call(updates: [])
    refute empty.ok?
    assert empty.error.present?
    assert_empty empty.updated
    assert_empty empty.errors

    items = 26.times.map { |i| { id: @a.id, status: "saved", notes: "n#{i}" } }
    over = Employment::BulkUpdateApplicationStatuses.new.call(updates: items)
    refute over.ok?
    assert_match(/25|max/i, over.error)
    assert_empty over.updated
  end

  private

  def create_app!(name)
    Employment::CreateApplication.new.call(
      company_name: name, role_title: "SSE", ats_provider: "other", resume_variant: "swe",
      jd_url: "https://example.com/jobs/#{name.parameterize}"
    ).application
  end
end
