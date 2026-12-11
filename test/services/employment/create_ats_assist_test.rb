# frozen_string_literal: true

require "test_helper"

class Employment::CreateAtsAssistTest < ActiveSupport::TestCase
  test "creates pending assist with provider" do
    result = Employment::CreateAtsAssist.new.call(raw_url: "https://jobs.lever.co/acme/abc")
    assert result.ok?
    assert_equal "pending", result.assist.status
    assert_equal "lever", result.assist.ats_provider
  end

  test "blocks when another assist is in flight" do
    Employment::AtsAssist.create!(source_url: "https://jobs.ashbyhq.com/a/1", ats_provider: "ashby")
    result = Employment::CreateAtsAssist.new.call(raw_url: "https://jobs.gem.com/b/2")
    assert_not result.ok?
    assert_match(/in-flight/, result.error)
  end

  test "reuses ready assist for same canonical url" do
    ready = Employment::AtsAssist.create!(
      source_url: "https://jobs.ashbyhq.com/linqapp/role-1",
      canonical_url: "https://jobs.ashbyhq.com/linqapp/role-1",
      ats_provider: "ashby",
      status: "ready",
      jd_text: "old",
      role_title: "Old"
    )
    result = Employment::CreateAtsAssist.new.call(raw_url: "https://jobs.ashbyhq.com/linqapp/role-1")
    assert result.ok?
    assert_equal ready.id, result.assist.id
    assert_equal "pending", result.assist.status
    assert_nil result.assist.jd_text
    assert_nil result.assist.role_title
    assert_equal 1, Employment::AtsAssist.where(source_url: ready.source_url).count
  end
end
