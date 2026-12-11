# frozen_string_literal: true

module Clients
  # Sole writer for Clients::Lead#last_touched_at.
  class LogTouch
    def call(lead, touch_type:, notes: nil, at: Time.current)
      touch = nil
      Lead.transaction do
        touch = lead.touches.create!(touch_type: touch_type, notes: notes)
        lead.update!(last_touched_at: at)
      end
      touch
    end
  end
end
