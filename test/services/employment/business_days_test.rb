# frozen_string_literal: true

require "test_helper"

class Employment::BusinessDaysTest < ActiveSupport::TestCase
  test "skips weekends when adding business days" do
    friday = Time.zone.parse("2026-12-04 10:00:00") # Friday
    result = Employment::BusinessDays.add(from: friday, days: 1)
    assert_equal Date.new(2026, 12, 7), result.to_date # Monday
  end
end
