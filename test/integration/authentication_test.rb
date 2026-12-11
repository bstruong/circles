# frozen_string_literal: true

require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "requires sign in when auth bypass is off" do
    get conference_root_path
    assert_redirected_to new_user_session_path
  end

  test "dev auth bypass auto-signs the seed owner" do
    ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true"
    get conference_root_path
    assert_response :success
    assert_match users(:owner).email, response.body
  ensure
    ENV.delete("CIRCLES_DEV_AUTH_BYPASS")
  end

  test "production bypass requires CIRCLES_WORKSTATION flag" do
    controller = ApplicationController.new
    previous_env = Rails.env
    ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true"
    ENV.delete("CIRCLES_WORKSTATION")
    Rails.env = ActiveSupport::StringInquirer.new("production")

    assert_not controller.send(:dev_auth_bypass?)

    ENV["CIRCLES_WORKSTATION"] = "true"
    assert controller.send(:dev_auth_bypass?)
  ensure
    Rails.env = previous_env
    ENV.delete("CIRCLES_DEV_AUTH_BYPASS")
    ENV.delete("CIRCLES_WORKSTATION")
  end
end
