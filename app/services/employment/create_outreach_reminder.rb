# frozen_string_literal: true

module Employment
  class CreateOutreachReminder
    Result = Data.define(:ok?, :reminder, :error)

    def call(opportunity, due_at:, title: nil, notes: nil, contact_id: nil)
      due = parse_due_at(due_at)
      return Result.new(ok?: false, reminder: nil, error: "due_at can't be blank") if due.nil?

      if contact_id.present?
        return Result.new(ok?: false, reminder: nil, error: "OutreachContact not found") unless OutreachContact.exists?(id: contact_id)
      end

      reminder = nil
      OutreachOpportunity.transaction do
        reminder = opportunity.reminders.create!(
          title: title.to_s.strip.presence || "Follow up",
          due_at: due,
          status: "pending",
          notes: notes.to_s.strip.presence
        )
        SyncOpportunityNextReminder.new.call(opportunity)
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
