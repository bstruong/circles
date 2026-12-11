# frozen_string_literal: true

require "test_helper"

class Employment::AtsHydrateTest < ActiveSupport::TestCase
  test "applies ashby gem greenhouse and marks empty jd failed" do
    %w[ashby gem greenhouse].each do |provider|
      url = JSON.parse(file_fixture("ats_hydrate/#{provider}.json").read)["canonical_url"]
      assist = Employment::AtsAssist.create!(source_url: url, ats_provider: provider, status: "hydrating")
      Employment::AtsHydrate.new.apply_json!(assist, file_fixture("ats_hydrate/#{provider}.json").read)
      assert_equal "ready", assist.reload.status, provider
    end

    bad = Employment::AtsAssist.create!(source_url: "https://jobs.lever.co/x/y", ats_provider: "lever")
    assert_raises(ArgumentError) {
      Employment::AtsHydrate.new.apply_json!(bad, { ats_provider: "lever", jd_text: "" }.to_json)
    }
    assert_equal "failed", bad.reload.status
    assert_match(/empty job description/, bad.error_message)
  end
end
