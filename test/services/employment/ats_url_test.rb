# frozen_string_literal: true

require "test_helper"

class Employment::AtsUrlTest < ActiveSupport::TestCase
  test "parses allowlisted hosts" do
    r = Employment::AtsUrl.parse("https://boards.greenhouse.io/acme/jobs/1#x")
    assert r.ok?
    assert_equal "greenhouse", r.provider
    assert_equal "https://boards.greenhouse.io/acme/jobs/1", r.url
  end

  test "rejects unsupported hosts" do
    r = Employment::AtsUrl.parse("https://linkedin.com/jobs/view/1")
    assert_not r.ok?
    assert_match(/unsupported ATS host/, r.error)
  end
end
