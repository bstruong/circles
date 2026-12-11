# frozen_string_literal: true

require "test_helper"

class MissionControlJobsTest < ActionDispatch::IntegrationTest
  test "requires sign in for /jobs when auth bypass is off" do
    get "/jobs"
    assert_includes [ 302, 401 ], response.status
    assert_not_predicate response, :successful?
  end

  test "signed-in user can open /jobs" do
    ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true"
    get "/jobs"
    assert_response :success
  ensure
    ENV.delete("CIRCLES_DEV_AUTH_BYPASS")
  end

  test "nav links to Jobs" do
    ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true"
    get conference_root_path
    assert_response :success
    assert_select "a[href='/jobs']", text: "Jobs"
  ensure
    ENV.delete("CIRCLES_DEV_AUTH_BYPASS")
  end
end
