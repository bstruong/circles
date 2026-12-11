# frozen_string_literal: true

module Employment
  class CompleteOutreachReminder
    Result = Data.define(:ok?, :reminder, :error)

    def call(reminder, schedule_next: true)
      OutreachOpportunity.transaction do
        reminder.status = "done"
        reminder.completed_at = Time.current
        reminder.save!
        opportunity = reminder.opportunity
        SyncOpportunityNextReminder.new.call(opportunity)
        ScheduleAutoFollowUp.new.call(opportunity, from: reminder.completed_at) if schedule_next
      end

      Result.new(ok?: true, reminder: reminder, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, reminder: e.record, error: e.record.errors.full_messages.to_sentence)
    end
  end
end
