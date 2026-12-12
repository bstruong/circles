class Employment::Application < ApplicationRecord
  self.table_name = "employment_applications"

  PROVIDERS = (%w[ashby gem greenhouse lever other]).freeze
  STATUSES = %w[saved applied recruiter interview offer rejected ghosted withdrawn].freeze
  CLOSED = %w[rejected ghosted withdrawn].freeze

  # Form-only catalog keys (Log application); not DB columns after M6.
  attr_accessor :resume_variant, :cover_variant

  belongs_to :ats_assist, class_name: "Employment::AtsAssist", optional: true
  belongs_to :job, class_name: "Employment::Job", optional: true
  belongs_to :outreach_opportunity, class_name: "Employment::OutreachOpportunity", optional: true
  belongs_to :resume_document, class_name: "Employment::Document"
  belongs_to :cover_document, class_name: "Employment::Document", optional: true

  validates :company_name, :role_title, :status, :ats_provider, :jd_url, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :ats_provider, inclusion: { in: PROVIDERS }, allow_blank: true
  validates :jd_url, uniqueness: true,
    format: { with: /\Ahttps?:\/\/.+\z/i, message: "must be http(s)" }

  scope :active, -> { where.not(status: CLOSED) }
  scope :applied_or_beyond, -> { where(status: %w[applied recruiter interview offer]) }

  def resume_label = resume_document&.label.presence || "—"
  def cover_label = cover_document&.label.presence || "—"
end
