# frozen_string_literal: true

module Conference
  class DueThisWeek
    def call(as_of: Date.current)
      Connection.includes(:event)
        .where("next_touch_due IS NOT NULL AND next_touch_due <= ?", as_of + 7.days)
        .order(:next_touch_due)
    end
  end
end
