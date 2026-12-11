class Clients::Touch < ApplicationRecord
  self.table_name = "lead_touches"

  belongs_to :lead, class_name: "Clients::Lead", foreign_key: :client_lead_id, inverse_of: :touches

  validates :touch_type, presence: true
end
