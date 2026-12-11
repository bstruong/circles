# frozen_string_literal: true

module Employment
  module BusinessDays
    module_function

    def add(from:, days:)
      raise ArgumentError, "days must be positive" unless days.is_a?(Integer) && days.positive?

      time = from.to_time
      added = 0
      while added < days
        time += 1.day
        next if time.on_weekend?

        added += 1
      end
      time
    end
  end
end
