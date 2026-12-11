class Employment::Job < ApplicationRecord
  self.table_name = "jobs"

  LABELS = %w[strong maybe skip].freeze
  STATUSES = %w[inbox interested applied recruiter onsite offer rejected passed].freeze

  belongs_to :ats_board, class_name: "Employment::AtsBoard", inverse_of: :jobs

  validates :external_id, :title, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :label, inclusion: { in: LABELS }, allow_nil: true
  validates :external_id, uniqueness: { scope: :ats_board_id }

  scope :unscored, -> { where(score: nil) }
  scope :strong_or_maybe, -> { where(label: %w[strong maybe]) }
  scope :pipeline, -> { where.not(status: "inbox") }
end
