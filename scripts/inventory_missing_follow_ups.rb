# frozen_string_literal: true

# Read-only missing follow-up inventory for outreach opportunities.
# Run: bin/rails runner scripts/inventory_missing_follow_ups.rb

class Employment::InventoryMissingFollowUps
  Report = Struct.new(:missing_count, :rows, keyword_init: true)

  def self.call
    rows = Employment::OutreachOpportunity
      .where.not(stage: Employment::OutreachOpportunity::CLOSED + [ "paused" ])
      .includes(:reminders)
      .find_each
      .filter_map { |opp| row_for(opp) }
    Report.new(missing_count: rows.size, rows: rows)
  end

  def self.format_report(report)
    out = format("missing_count: %d\n", report.missing_count)
    report.rows.each do |r|
      out << format(
        "  [missing] id=%s company=%s stage=%s next_step=%s proposed_due_at=%s\n",
        r[:id], r[:company_name], r[:stage], r[:next_step], r[:proposed_due_at]
      )
    end
    out
  end

  def self.row_for(opp)
    return nil if Employment::FollowUpCadence.stop?(opp)
    return nil unless opp.reminders.pending_or_snoozed.empty?

    step = Employment::FollowUpCadence.next_step_index(
      opp, auto_title: Employment::LogOutreachTouch::AUTO_TITLE
    )
    due = Employment::FollowUpCadence.due_at(from: opp.last_touched_at, step: step)
    due = Employment::FollowUpCadence.due_at(from: Time.current, step: step) if due < Time.current
    {
      id: opp.id, company_name: opp.company_name, stage: opp.stage,
      last_touched_at: opp.last_touched_at, next_step: step, proposed_due_at: due
    }
  end
  private_class_method :row_for
end

if $PROGRAM_NAME.end_with?("inventory_missing_follow_ups.rb")
  puts Employment::InventoryMissingFollowUps.format_report(
    Employment::InventoryMissingFollowUps.call
  )
end
