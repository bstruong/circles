class Clients::Lead < ApplicationRecord
  self.table_name = "client_leads"

  STAGES = %w[new contacted discovery proposal won lost].freeze

  has_many :touches, class_name: "Clients::Touch", foreign_key: :client_lead_id,
    inverse_of: :lead, dependent: :restrict_with_exception
  has_many :outreach_drafts, class_name: "Clients::OutreachDraft", foreign_key: :client_lead_id,
    inverse_of: :lead, dependent: :restrict_with_exception

  validates :name, :stage, presence: true
  validates :stage, inclusion: { in: STAGES }
end
