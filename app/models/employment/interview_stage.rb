class Employment::InterviewStage < ApplicationRecord
  self.table_name = "employment_interview_stages"

  STAGE_KINDS = Employment::StageTemplateStep::STAGE_KINDS
  STATUSES = %w[planned scheduled done skipped canceled].freeze

  belongs_to :interview_process, class_name: "Employment::InterviewProcess"
  belongs_to :interviewer_contact, class_name: "Employment::OutreachContact", optional: true

  validates :position, :stage_kind, :label, :status, presence: true
  validates :stage_kind, inclusion: { in: STAGE_KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :position, uniqueness: { scope: :interview_process_id }
end
