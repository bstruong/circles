# frozen_string_literal: true

require "test_helper"

class Employment::AtsQuestionFilterTest < ActiveSupport::TestCase
  test "keeps why and required answerable; drops contact and resume file" do
    result = Employment::AtsQuestionFilter.new.call(
      [
        { "label" => "Name", "required" => true, "input_type" => "text", "id" => "_systemfield_name" },
        { "label" => "Email", "required" => true, "input_type" => "email" },
        { "label" => "Resume", "required" => true, "input_type" => "file" },
        { "label" => "LinkedIn", "required" => true, "input_type" => "url" },
        { "label" => "Why do you want to work at Linq?", "required" => false, "input_type" => "textarea" },
        { "label" => "Gender", "required" => false, "input_type" => "select-one" }
      ],
      company_name: "Linq"
    )
    labels = result.kept.map { |q| q["label"] }
    assert_includes labels, "Why do you want to work at Linq?"
    assert_includes labels, "LinkedIn"
    assert_not_includes labels, "Name"
    assert_not_includes labels, "Email"
    assert_not_includes labels, "Resume"
    assert_not_includes labels, "Gender"
    assert_includes result.omitted, "Name"
  end

  test "why regex hits motivation prompts" do
    result = Employment::AtsQuestionFilter.new.call(
      [ { "label" => "What draws you to this role?", "input_type" => "textarea" } ]
    )
    assert_equal 1, result.kept.size
    assert_equal "why_company", result.kept.first["keep_reason"]
  end
end
