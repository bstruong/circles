class Conference::Connection < ApplicationRecord
  CADENCES = %w[weekly monthly quarterly semi_annual].freeze

  belongs_to :event, class_name: "Conference::Event",
    foreign_key: :conference_event_id, inverse_of: :connections
  has_many :touches, class_name: "Conference::Touch",
    foreign_key: :conference_connection_id, inverse_of: :connection, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :cadence, presence: true, inclusion: { in: CADENCES }
end
