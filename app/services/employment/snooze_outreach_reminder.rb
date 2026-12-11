# frozen_string_literal: true

module Employment
  # Reschedule a pending/snoozed reminder to a new due_at (status becomes snoozed).
  class SnoozeOutreachReminder
    Result = Data.define(:ok?, :reminder, :error)

    def call(reminder, due_at:)
      due = parse_due_at(due_at)
      return Result.new(ok?: false, reminder: reminder, error: "due_at can't be blank") if due.nil?
      unless reminder.status.in?(%w[pending snoozed])
        return Result.new(ok?: false, reminder: reminder, error: "reminder must be pending or snoozed")
      end

      OutreachOpportunity.transaction do
        reminder.update!(status: "snoozed", due_at: due, snooze_until: due)
        SyncOpportunityNextReminder.new.call(reminder.opportunity)
      end

      Result.new(ok?: true, reminder: reminder, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, reminder: e.record, error: e.record.errors.full_messages.to_sentence)
    end

    private

    def parse_due_at(value)
      return nil if value.blank?

      Time.iso8601(value.to_s)
    rescue ArgumentError
      Time.zone.parse(value.to_s)
    end
  end
end
