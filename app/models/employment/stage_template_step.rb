class Employment::StageTemplateStep < ApplicationRecord
  self.table_name = "employment_stage_template_steps"

  STAGE_KINDS = %w[phone_screen technical onsite manager other].freeze

  belongs_to :stage_template, class_name: "Employment::StageTemplate"

  validates :position, :stage_kind, :default_label, presence: true
  validates :stage_kind, inclusion: { in: STAGE_KINDS }
  validates :position, uniqueness: { scope: :stage_template_id }
end
