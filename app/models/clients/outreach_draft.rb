class Clients::OutreachDraft < ApplicationRecord
  self.table_name = "lead_outreach_drafts"

  STATUSES = %w[pending_frontier approved rejected].freeze

  belongs_to :lead, class_name: "Clients::Lead", foreign_key: :client_lead_id, inverse_of: :outreach_drafts

  validates :channel, :review_status, presence: true
  validates :review_status, inclusion: { in: STATUSES }
end
