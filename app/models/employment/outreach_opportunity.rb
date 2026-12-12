class Employment::OutreachOpportunity < ApplicationRecord
  self.table_name = "employment_outreach_opportunities"

  STAGES = %w[
    lead inbound_new conversing screening interviewing offer
    paused closed_no_fit closed_ghosted closed_hired_elsewhere closed_accepted converted
  ].freeze
  CLOSED = %w[closed_no_fit closed_ghosted closed_hired_elsewhere closed_accepted converted].freeze
  SOURCES = %w[email manual referral other].freeze

  # Keep AR aligned with the DB column default; `lead` remains an optional stage.
  attribute :stage, :string, default: "inbound_new"

  belongs_to :primary_contact, class_name: "Employment::OutreachContact"
  has_many :touches, class_name: "Employment::OutreachTouch",
    foreign_key: :outreach_opportunity_id, inverse_of: :opportunity,
    dependent: :restrict_with_exception
  has_many :reminders, class_name: "Employment::OutreachReminder",
    foreign_key: :outreach_opportunity_id, inverse_of: :opportunity,
    dependent: :restrict_with_exception
  has_many :commitments, class_name: "Employment::Commitment",
    foreign_key: :outreach_opportunity_id, inverse_of: :opportunity,
    dependent: :restrict_with_exception

  validates :company_name, :role_title, :stage, :source, :last_touched_at, presence: true
  validates :stage, inclusion: { in: STAGES }
  validates :source, inclusion: { in: SOURCES }
  validates :jd_url, format: { with: /\Ahttps?:\/\/.+\z/i, message: "must be http(s)" },
    allow_blank: true

  before_validation :default_last_touched_at

  scope :open, -> { where.not(stage: CLOSED) }

  private

  def default_last_touched_at
    self.last_touched_at ||= Time.current
  end
end
