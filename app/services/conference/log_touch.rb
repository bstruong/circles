# frozen_string_literal: true

module Conference
  # Sole writer for Conference::Connection#last_touched_at / #next_touch_due.
  class LogTouch
    def call(connection, touch_type:, notes: nil, at: Time.current)
      touch = nil
      Connection.transaction do
        touch = connection.touches.create!(touch_type: touch_type, notes: notes)
        connection.update!(
          last_touched_at: at,
          next_touch_due: Cadence.next_due(from: at.to_date, cadence: connection.cadence)
        )
      end
      touch
    end
  end
end
