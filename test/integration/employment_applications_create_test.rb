# frozen_string_literal: true

require "test_helper"

class EmploymentApplicationsCreateTest < ActionDispatch::IntegrationTest
  setup do
    ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true"
    Employment::SeedCatalogDocuments.new.call
  end

  teardown { ENV.delete("CIRCLES_DEV_AUTH_BYPASS") }

  test "blank ats_provider re-renders form with errors and creates no row" do
    assert_no_difference -> { Employment::Application.count } do
      post employment_applications_path, params: {
        application: {
          company_name: "Splash", role_title: "SSE",
          jd_url: "https://example.com/jobs/splash", status: "saved",
          ats_provider: "", resume_variant: "swe", cover_variant: ""
        }
      }
    end
    assert_response :unprocessable_entity
    assert_match(/Could not log application/, response.body)
    assert_match(/Ats provider can(?:&#39;|')t be blank/, response.body)
    assert_select "input[name='application[company_name]'][value='Splash']"
  end

  test "filled ats_provider log application persists" do
    assert_difference -> { Employment::Application.count }, 1 do
      post employment_applications_path, params: {
        application: {
          company_name: "SplashOk", role_title: "SSE",
          jd_url: "https://example.com/jobs/splash-ok", status: "saved",
          ats_provider: "other", resume_variant: "swe", cover_variant: ""
        }
      }
    end
    assert_redirected_to employment_root_path
    assert_equal "other", Employment::Application.find_by!(company_name: "SplashOk").ats_provider
  ensure
    Employment::Application.where(company_name: "SplashOk").delete_all
  end
end
