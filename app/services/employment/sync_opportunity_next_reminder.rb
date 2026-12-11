# frozen_string_literal: true

module Employment
  # Denormalize the soonest open reminder due_at onto the opportunity.
  class SyncOpportunityNextReminder
    def call(opportunity)
      next_at = opportunity.reminders.pending_or_snoozed.minimum(:due_at)
      opportunity.update!(next_reminder_at: next_at)
    end
  end
end
