class Employment::Commitment < ApplicationRecord
  self.table_name = "employment_commitments"

  OWNER_KINDS = %w[self contact].freeze
  STATUSES = %w[open done canceled broken].freeze

  belongs_to :opportunity, class_name: "Employment::OutreachOpportunity",
    foreign_key: :outreach_opportunity_id, inverse_of: :commitments
  belongs_to :contact, class_name: "Employment::OutreachContact",
    foreign_key: :outreach_contact_id, optional: true
  has_many :touches, class_name: "Employment::OutreachTouch",
    foreign_key: :commitment_id, inverse_of: :commitment, dependent: :nullify
  has_many :nudge_reminders, class_name: "Employment::OutreachReminder",
    foreign_key: :source_commitment_id, inverse_of: :source_commitment, dependent: :nullify

  validates :owner_kind, :description, :due_at, :status, presence: true
  validates :owner_kind, inclusion: { in: OWNER_KINDS }
  validates :status, inclusion: { in: STATUSES }
  validate :contact_present_when_contact_owned

  private

  def contact_present_when_contact_owned
    return unless owner_kind == "contact" && contact.blank?
    errors.add(:contact, "can't be blank")
  end
end
