class Employment::StageTemplate < ApplicationRecord
  self.table_name = "employment_stage_templates"

  has_many :steps, -> { order(:position) }, class_name: "Employment::StageTemplateStep",
    foreign_key: :stage_template_id, inverse_of: :stage_template,
    dependent: :restrict_with_exception

  validates :name, presence: true
  validates :is_default, inclusion: { in: [ true, false ] }

  scope :defaults, -> { where(is_default: true) }
end
