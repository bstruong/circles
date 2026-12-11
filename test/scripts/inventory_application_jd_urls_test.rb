# frozen_string_literal: true

require "test_helper"
require Rails.root.join("scripts/inventory_application_jd_urls")

# Red→green — PR2 read-only jd_url inventory under scripts/.
class InventoryApplicationJdUrlsTest < ActiveSupport::TestCase
  INDEX = "index_employment_applications_on_jd_url"

  setup do
    Employment::SeedCatalogDocuments.new.call
    @resume = Employment::Document.find_by!(catalog_key: "swe")
  end

  def make_app!(company:, jd_url:, validate: true)
    app = Employment::Application.new(
      company_name: company, role_title: "SSE", jd_url: jd_url,
      ats_provider: "other", status: "saved", resume_document: @resume
    )
    validate ? app.tap(&:save!) : (app.save!(validate: false) && app)
  end

  test "reports null jd_url counts and ids" do
    skip "null/blank inserts require pre-PR3 nullable jd_url"
  end

  test "reports blank jd_url separately from null" do
    skip "null/blank inserts require pre-PR3 nullable jd_url"
  end

  test "reports duplicate non-blank jd_url groups with ids" do
    conn = ActiveRecord::Base.connection
    conn.remove_index :employment_applications, name: INDEX
    begin
      url = "https://example.com/jobs/dup-ops"
      a = make_app!(company: "DupA", jd_url: url)
      b = make_app!(company: "DupB", jd_url: url, validate: false)
      make_app!(company: "Unique", jd_url: "https://example.com/jobs/unique-ops")
      report = Employment::InventoryApplicationJdUrls.call
      assert_equal 1, report.duplicate_group_count
      assert_equal 2, report.duplicate_row_count
      group = report.duplicate_groups.find { |g| g[:jd_url] == url }
      assert group
      assert_equal [ a.id, b.id ].sort, group[:ids].sort
      Employment::Application.where(id: [ a.id, b.id ]).delete_all
    ensure
      unless conn.index_exists?(:employment_applications, :jd_url, name: INDEX)
        conn.add_index :employment_applications, :jd_url, unique: true, name: INDEX
      end
    end
  end

  test "call is read-only" do
    row = make_app!(company: "Stable", jd_url: "https://example.com/jobs/stable")
    before = [ Employment::Application.count, row.reload.jd_url ]
    Employment::InventoryApplicationJdUrls.call
    assert_equal before, [ Employment::Application.count, row.reload.jd_url ]
  end

  test "format_report includes counts and offending ids" do
    skip "null/blank inserts require pre-PR3 nullable jd_url"
  end

  test "script source has no mutating SQL keywords" do
    src = Rails.root.join("scripts/inventory_application_jd_urls.rb").read
    refute_match(/\b(INSERT|UPDATE|DELETE|TRUNCATE|ALTER|DROP)\b/i, src)
  end
end
