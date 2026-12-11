# frozen_string_literal: true

# Read-only jd_url inventory for employment_applications.
# Run: bin/rails runner scripts/inventory_application_jd_urls.rb

class Employment::InventoryApplicationJdUrls
  Report = Struct.new(
    :null_count, :null_ids, :blank_count, :blank_ids,
    :duplicate_group_count, :duplicate_row_count, :duplicate_groups,
    keyword_init: true
  )

  def self.call
    nulls = Employment::Application.where(jd_url: nil).pluck(:id)
    blanks = Employment::Application.where.not(jd_url: nil)
      .where("btrim(jd_url) = ''").pluck(:id)
    groups = duplicate_groups
    Report.new(
      null_count: nulls.size, null_ids: nulls,
      blank_count: blanks.size, blank_ids: blanks,
      duplicate_group_count: groups.size,
      duplicate_row_count: groups.sum { |g| g[:ids].size },
      duplicate_groups: groups
    )
  end

  def self.format_report(report)
    out = format("null_count: %d\nnull_ids: %s\n", report.null_count, report.null_ids.sort)
    out << format("blank_count: %d\nblank_ids: %s\n", report.blank_count, report.blank_ids.sort)
    out << format("duplicate_group_count: %d\n", report.duplicate_group_count)
    out << format("duplicate_row_count: %d\n", report.duplicate_row_count)
    report.duplicate_groups.each do |g|
      out << format("  [dup] %s => %s\n", g[:jd_url], g[:ids].sort)
    end
    out
  end

  def self.duplicate_groups
    rows = Employment::Application.where.not(jd_url: nil)
      .where("btrim(jd_url) != ''").order(:jd_url).pluck(:jd_url, :id)
    rows.group_by(&:first).filter_map do |url, pairs|
      ids = pairs.map(&:last)
      { jd_url: url, ids: ids } if ids.size > 1
    end
  end
  private_class_method :duplicate_groups
end

if $PROGRAM_NAME.end_with?("inventory_application_jd_urls.rb")
  puts Employment::InventoryApplicationJdUrls.format_report(
    Employment::InventoryApplicationJdUrls.call
  )
end
