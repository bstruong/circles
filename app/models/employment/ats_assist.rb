class Employment::AtsAssist < ApplicationRecord
  self.table_name = "ats_assists"

  PROVIDERS = %w[ashby gem greenhouse lever].freeze
  STATUSES = %w[pending hydrating ready failed].freeze

  belongs_to :job, class_name: "Employment::Job", optional: true

  validates :source_url, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :ats_provider, inclusion: { in: PROVIDERS }, allow_nil: true

  scope :pending_or_hydrating, -> { where(status: %w[pending hydrating]) }
  scope :ready, -> { where(status: "ready") }
  scope :failed, -> { where(status: "failed") }
  scope :in_queue, -> { where(dismissed_at: nil) }

  # Employment dashboard subscribes; status/prompt updates morph without hard refresh.
  broadcasts_refreshes_to ->(_) { "employment_ats_assists" }

  def dismiss!
    update!(dismissed_at: Time.current)
  end
end
