# frozen_string_literal: true

require "test_helper"

class Employment::ProfileTest < ActiveSupport::TestCase
  test "loads linkedin and github links from yaml" do
    profile = Employment::Profile.load
    assert_equal "https://www.linkedin.com/in/example", profile.linkedin_url
    assert_equal "https://github.com/example", profile.github_url
  end

  test "follow_up_business_days defaults to five from profile yaml" do
    assert_equal 5, Employment::Profile.load.follow_up_business_days
  end

  test "apply_follow_up_days defaults to seven from profile yaml" do
    assert_equal 7, Employment::Profile.load.apply_follow_up_days
  end
end
