# frozen_string_literal: true

module Employment
  # Sole writer for Outreach touch rows + opportunity/contact last_touched_at.
  # Schedules/clears follow-up reminders via FollowUpCadence.
  class LogOutreachTouch
    Result = Data.define(:ok?, :touch, :error)
    AUTO_TITLE = "Follow up if no reply"

    def call(opportunity, touch_type:, notes:, contact_id: nil, touched_at: nil)
      at = touched_at.present? ? Time.zone.parse(touched_at.to_s) : Time.current
      at ||= Time.current
      touch = nil

      OutreachOpportunity.transaction do
        attrs = {
          touch_type: touch_type,
          notes: notes,
          touched_at: at
        }
        attrs[:outreach_contact_id] = contact_id if contact_id.present?
        touch = opportunity.touches.create!(attrs)
        opportunity.update!(last_touched_at: at)
        if contact_id.present?
          OutreachContact.find(contact_id).update!(last_touched_at: at)
        end
        apply_follow_up_cadence!(opportunity, touch_type: touch_type, touched_at: at)
      end

      Result.new(ok?: true, touch: touch, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, touch: e.record, error: e.record.errors.full_messages.to_sentence)
    rescue ActiveRecord::RecordNotFound => e
      Result.new(ok?: false, touch: nil, error: e.message)
    end

    private

    def apply_follow_up_cadence!(opportunity, touch_type:, touched_at:)
      if OutreachTouch::INBOUND_CLEAR_TYPES.include?(touch_type)
        opportunity.reminders.pending_or_snoozed.where(title: AUTO_TITLE).find_each do |reminder|
          result = CompleteOutreachReminder.new.call(reminder, schedule_next: false)
          raise ActiveRecord::RecordInvalid, result.reminder unless result.ok?
        end
        return
      end

      return unless OutreachTouch::OUTBOUND_FOLLOW_UP_TYPES.include?(touch_type)

      ScheduleAutoFollowUp.new.call(opportunity, from: touched_at)
    end
  end
end
