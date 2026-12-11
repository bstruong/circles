# frozen_string_literal: true

module Employment
  # Pure follow-up gap policy. Writers own persistence and idempotency.
  # Ladder never ends: after step 2, every further step is ~30 calendar days.
  module FollowUpCadence
    module_function

    Gap = Data.define(:amount, :kind) # kind: :business | :calendar

    def gap_for(step)
      raise ArgumentError, "step must be a non-negative Integer" unless step.is_a?(Integer) && step >= 0

      case step
      when 0 then Gap.new(amount: Profile.load.follow_up_business_days, kind: :business)
      when 1 then Gap.new(amount: 7, kind: :calendar)
      when 2 then Gap.new(amount: 14, kind: :calendar)
      else Gap.new(amount: 30, kind: :calendar)
      end
    end

    def due_at(from:, step:)
      gap = gap_for(step)
      time = from.to_time
      case gap.kind
      when :business then BusinessDays.add(from: time, days: gap.amount)
      when :calendar then time + gap.amount.days
      else raise ArgumentError, "unknown gap kind: #{gap.kind}"
      end
    end

    def stop?(opportunity)
      stage = opportunity.stage.to_s
      OutreachOpportunity::CLOSED.include?(stage) || stage == "paused"
    end

    # Done auto reminders since the latest inbound clear; 0 after a reply streak break.
    def next_step_index(opportunity, auto_title:)
      last_inbound_at = opportunity.touches
        .where(touch_type: OutreachTouch::INBOUND_CLEAR_TYPES)
        .maximum(:touched_at)
      scope = opportunity.reminders.where(title: auto_title, status: "done")
      scope = scope.where("completed_at > ?", last_inbound_at) if last_inbound_at
      scope.count
    end
  end
end
