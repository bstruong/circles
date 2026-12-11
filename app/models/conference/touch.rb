class Conference::Touch < ApplicationRecord
  belongs_to :connection, class_name: "Conference::Connection",
    foreign_key: :conference_connection_id, inverse_of: :touches

  validates :touch_type, presence: true
end
