class Employment::AtsBoard < ApplicationRecord
  self.table_name = "ats_boards"

  ATS = %w[greenhouse ashby lever sfruby manual].freeze

  has_many :jobs, class_name: "Employment::Job", foreign_key: :ats_board_id,
    inverse_of: :ats_board, dependent: :restrict_with_exception

  validates :name, :ats, presence: true
  validates :ats, inclusion: { in: ATS }

  scope :enabled, -> { where(enabled: true) }
end
