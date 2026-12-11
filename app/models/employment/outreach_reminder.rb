class Employment::OutreachReminder < ApplicationRecord
  self.table_name = "employment_outreach_reminders"

  STATUSES = %w[pending snoozed done canceled].freeze

  belongs_to :opportunity, class_name: "Employment::OutreachOpportunity",
    foreign_key: :outreach_opportunity_id, inverse_of: :reminders
  belongs_to :source_commitment, class_name: "Employment::Commitment", optional: true,
    inverse_of: :nudge_reminders

  validates :title, :due_at, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :snooze_until_when_snoozed
  validate :completed_at_when_done

  scope :pending_or_snoozed, -> { where(status: %w[pending snoozed]) }

  private

  def snooze_until_when_snoozed
    return unless status == "snoozed"
    return if snooze_until.present?

    errors.add(:snooze_until, "can't be blank")
  end

  def completed_at_when_done
    return unless status == "done"
    return if completed_at.present?

    errors.add(:completed_at, "can't be blank")
  end
end
