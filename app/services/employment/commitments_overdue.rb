# frozen_string_literal: true

module Employment
  class CommitmentsOverdue
    Result = Data.define(:ok?, :commitments, :error)
    OWNERS = %w[self contact].freeze

    def call(owner: nil)
      filter = owner.to_s.strip.presence
      filter = nil if filter == "both"
      if filter && !OWNERS.include?(filter)
        return Result.new(ok?: false, commitments: [], error: "owner is invalid")
      end

      scope = Commitment.where(status: "open").where("due_at < ?", Time.current)
      scope = scope.where(owner_kind: filter) if filter
      rows = scope.includes(:opportunity).order(due_at: :asc).map do |cmt|
        ensure_nudge!(cmt) if cmt.owner_kind == "contact"
        {
          id: cmt.id,
          company_name: cmt.opportunity.company_name,
          owner_kind: cmt.owner_kind,
          description: cmt.description,
          days_overdue: (Time.zone.today - cmt.due_at.in_time_zone.to_date).to_i,
          due_at: cmt.due_at
        }
      end
      Result.new(ok?: true, commitments: rows, error: nil)
    end

    private

    def ensure_nudge!(cmt)
      return if cmt.nudge_reminders.pending_or_snoozed.exists?

      OutreachOpportunity.transaction do
        cmt.opportunity.reminders.create!(
          title: "Commitment overdue", due_at: Time.current, status: "pending",
          source_commitment: cmt
        )
        SyncOpportunityNextReminder.new.call(cmt.opportunity)
      end
    rescue ActiveRecord::RecordNotUnique
      nil
    end
  end
end
