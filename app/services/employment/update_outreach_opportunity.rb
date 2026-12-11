# frozen_string_literal: true

module Employment
  class UpdateOutreachOpportunity
    Result = Data.define(:ok?, :opportunity, :error)

    ALLOWED = %i[stage notes location salary_note jd_url next_reminder_at].freeze

    def call(opportunity, attrs)
      h = attrs.to_h.symbolize_keys.slice(*ALLOWED)
      was_paused = opportunity.stage == "paused"
      opportunity.assign_attributes(h)
      if h.key?(:stage)
        if OutreachOpportunity::CLOSED.include?(opportunity.stage)
          opportunity.closed_at ||= Time.current
        else
          opportunity.closed_at = nil
        end
      end
      opportunity.last_touched_at = Time.current
      return Result.new(ok?: false, opportunity: opportunity, error: opportunity.errors.full_messages.to_sentence) unless opportunity.save

      resume_follow_up!(opportunity) if was_paused
      Result.new(ok?: true, opportunity: opportunity, error: nil)
    end

    private

    def resume_follow_up!(opportunity)
      return if FollowUpCadence.stop?(opportunity)

      ScheduleAutoFollowUp.new.call(opportunity, from: Time.current)
    end
  end
end
