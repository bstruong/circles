class Employment::InterviewProcess < ApplicationRecord
  self.table_name = "employment_interview_processes"

  STATUSES = %w[active paused won lost withdrawn].freeze

  belongs_to :source_lead, class_name: "Employment::OutreachOpportunity", optional: true
  belongs_to :source_application, class_name: "Employment::Application", optional: true
  belongs_to :stage_template, class_name: "Employment::StageTemplate", optional: true
  belongs_to :board_job, class_name: "Employment::Job", optional: true
  has_many :stages, -> { order(:position) }, class_name: "Employment::InterviewStage",
    foreign_key: :interview_process_id, inverse_of: :interview_process,
    dependent: :restrict_with_exception

  validates :company_name, :role_title, :status, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :exactly_one_source

  private

  def exactly_one_source
    lead = source_lead_id.present?
    app = source_application_id.present?
    return if lead ^ app
    errors.add(:base, "exactly one of source_lead_id or source_application_id required")
  end
end
