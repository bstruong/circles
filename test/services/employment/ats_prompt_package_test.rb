# frozen_string_literal: true

require "test_helper"

class Employment::AtsPromptPackageTest < ActiveSupport::TestCase
  def extract(**overrides)
    Employment::NormalizedAssistExtract.new(
      ats_provider: "greenhouse",
      canonical_url: "https://boards.greenhouse.io/acme/jobs/1",
      company_name: "Acme",
      role_title: "SE",
      jd_text: "Build integrations.",
      questions: [ { "label" => "Why?" } ],
      **overrides
    )
  end

  test "prompt package and apply extract persistence" do
    text = Employment::AtsPromptPackage.new(extract).call
    assert_match(/Do NOT submit/, text)
    assert_match(/Build integrations/, text)
    assert_match(/No draft-worthy questions/, Employment::AtsPromptPackage.new(extract(questions: [])).call)
    assert_match(/\(required\)/, Employment::AtsPromptPackage.new(
      extract(questions: [ { "label" => "Name", "required" => true } ])
    ).call)

    assist = Employment::AtsAssist.create!(source_url: extract.canonical_url, ats_provider: "greenhouse")
    Employment::ApplyAssistExtract.new.call(assist, extract(role_title: "SE", questions: []))
    assist.reload
    assert_equal "ready", assist.status
    assert_match(/Build integrations/, assist.prompt_package)
  end

  test "lens_for maps FDE SWE product and applied AI titles" do
    assert_equal "fde", Employment::AtsPromptPackage.lens_for("Forward Deployed Engineer")
    assert_equal "swe", Employment::AtsPromptPackage.lens_for("Software Engineer (L4)")
    assert_equal "swe", Employment::AtsPromptPackage.lens_for("Mid-level Software Engineer")
    assert_equal "product", Employment::AtsPromptPackage.lens_for("Product Engineer")
    assert_equal "applied_ai", Employment::AtsPromptPackage.lens_for("Applied AI Engineer")
  end

  test "prompt package names role family for applied AI" do
    text = Employment::AtsPromptPackage.new(extract(role_title: "Applied AI Engineer")).call
    assert_match(/Applied AI Engineer/, text)
    assert_match(/Role family for this JD/, text)
    assert_match(/production LLM/, text)
  end
end
