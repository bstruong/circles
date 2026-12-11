# frozen_string_literal: true

module Employment
  # Creates at most one open auto follow-up reminder using FollowUpCadence.
  class ScheduleAutoFollowUp
    def call(opportunity, from:)
      return nil if FollowUpCadence.stop?(opportunity)
      return nil if opportunity.reminders.pending_or_snoozed.exists?

      step = FollowUpCadence.next_step_index(opportunity, auto_title: LogOutreachTouch::AUTO_TITLE)
      due = FollowUpCadence.due_at(from: from, step: step)
      due = FollowUpCadence.due_at(from: Time.current, step: step) if due < Time.current
      result = CreateOutreachReminder.new.call(
        opportunity,
        due_at: due.iso8601,
        title: LogOutreachTouch::AUTO_TITLE,
        notes: "auto:follow_up step=#{step}"
      )
      raise ActiveRecord::RecordInvalid, result.reminder unless result.ok?

      result.reminder
    end
  end
end
