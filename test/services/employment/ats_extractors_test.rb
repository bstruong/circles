# frozen_string_literal: true

require "test_helper"

class Employment::AtsExtractorsTest < ActiveSupport::TestCase
  test "normalizes ashby and gem fixtures" do
    ashby = Employment::AtsExtractors.normalize(
      JSON.parse(file_fixture("ats_hydrate/ashby.json").read),
      fallback_url: "https://jobs.ashbyhq.com/acme/role-1"
    )
    assert_equal "ashby", ashby.ats_provider
    assert_match(/Rails/, ashby.jd_text)
    assert_equal 1, ashby.questions.size
    assert_match(/Why do you want/, ashby.questions.first["label"])
    assert_equal "textarea", ashby.questions.first["input_type"]
    assert_includes ashby.omitted_questions, "Name"

    gem = Employment::AtsExtractors.normalize(
      JSON.parse(file_fixture("ats_hydrate/gem.json").read),
      fallback_url: "https://jobs.gem.com/acme/se"
    )
    assert_equal "gem", gem.ats_provider
    # Optional non-why textarea dropped in v1 filter
    assert_equal 0, gem.questions.size
  end

  test "fails empty jd" do
    err = assert_raises(ArgumentError) {
      Employment::AtsExtractors.normalize(
        { "ats_provider" => "lever", "jd_text" => "  " },
        fallback_url: "https://jobs.lever.co/x"
      )
    }
    assert_match(/empty job description/, err.message)
  end
end
