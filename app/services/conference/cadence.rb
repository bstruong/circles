# frozen_string_literal: true

module Conference
  module Cadence
    INTERVALS = {
      "weekly" => 7,
      "monthly" => 30,
      "quarterly" => 90,
      "semi_annual" => 182
    }.freeze

    module_function

    def next_due(from:, cadence:)
      days = INTERVALS.fetch(cadence) { raise ArgumentError, "unknown cadence #{cadence}" }
      from + days.days
    end
  end
end
