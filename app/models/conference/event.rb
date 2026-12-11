class Conference::Event < ApplicationRecord
  has_many :connections, class_name: "Conference::Connection",
    foreign_key: :conference_event_id, inverse_of: :event, dependent: :restrict_with_exception

  validates :name, presence: true
end
