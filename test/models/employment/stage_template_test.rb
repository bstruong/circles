# frozen_string_literal: true

require "test_helper"

class Employment::StageTemplateTest < ActiveSupport::TestCase
  test "default seed creates ordered steps and is idempotent" do
    first = Employment::SeedDefaultStageTemplate.new.call
    assert first.is_default?
    assert_equal "Default interview stages", first.name
    assert_equal %w[phone_screen technical onsite manager], first.steps.map(&:stage_kind)
    assert_equal [ 1, 2, 3, 4 ], first.steps.map(&:position)
    assert first.steps.all? { |s| s.default_label.present? }

    t_count = Employment::StageTemplate.count
    s_count = Employment::StageTemplateStep.count
    second = Employment::SeedDefaultStageTemplate.new.call
    assert_equal first.id, second.id
    assert_equal t_count, Employment::StageTemplate.count
    assert_equal s_count, Employment::StageTemplateStep.count
  end

  test "rejects blank name and unknown stage_kind" do
    assert_not Employment::StageTemplate.new(name: "", is_default: false).valid?
    tmpl = Employment::StageTemplate.create!(name: "Alt", is_default: false)
    step = Employment::StageTemplateStep.new(
      stage_template: tmpl, position: 1, stage_kind: "panel", default_label: "Panel"
    )
    assert_not step.valid?
    assert_includes step.errors[:stage_kind], "is not included in the list"
  end
end
