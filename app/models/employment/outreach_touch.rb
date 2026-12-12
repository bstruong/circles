class Employment::OutreachTouch < ApplicationRecord
  self.table_name = "employment_outreach_touches"

  TYPES = %w[email_sent message_sent email_received call other].freeze
  INBOUND_CLEAR_TYPES = %w[email_received].freeze
  # All non-inbound touch types schedule the growing follow-up ladder.
  OUTBOUND_FOLLOW_UP_TYPES = (TYPES - INBOUND_CLEAR_TYPES).freeze

  belongs_to :opportunity, class_name: "Employment::OutreachOpportunity",
    foreign_key: :outreach_opportunity_id, inverse_of: :touches
  belongs_to :contact, class_name: "Employment::OutreachContact",
    foreign_key: :outreach_contact_id, optional: true
  belongs_to :commitment, class_name: "Employment::Commitment", optional: true,
    inverse_of: :touches

  validates :touch_type, :notes, :touched_at, presence: true
  validates :touch_type, inclusion: { in: TYPES }
end
