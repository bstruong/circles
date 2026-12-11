# frozen_string_literal: true

module Employment
  # Idempotent single default interview stage template (D12).
  class SeedDefaultStageTemplate
    NAME = "Default interview stages"
    STEPS = [
      [ 1, "phone_screen", "Phone screen" ],
      [ 2, "technical", "Technical" ],
      [ 3, "onsite", "Onsite" ],
      [ 4, "manager", "Manager" ]
    ].freeze

    def call
      template = StageTemplate.find_or_initialize_by(is_default: true)
      template.name = NAME
      template.save!
      STEPS.each do |position, kind, label|
        step = template.steps.find_or_initialize_by(position: position)
        step.assign_attributes(stage_kind: kind, default_label: label)
        step.save!
      end
      template
    end
  end
end
