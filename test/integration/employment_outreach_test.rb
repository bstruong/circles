# frozen_string_literal: true

require "test_helper"

class EmploymentOutreachTest < ActionDispatch::IntegrationTest
  setup { ENV["CIRCLES_DEV_AUTH_BYPASS"] = "true" }
  teardown { ENV.delete("CIRCLES_DEV_AUTH_BYPASS") }

  test "outreach home lists SoT opportunities and carnelian copy" do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
    Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "Staff Platform Engineer",
      stage: "inbound_new", source: "manual", primary_contact: contact
    )
    get employment_outreach_path
    assert_response :success
    assert_match(/Reminder tray/, response.body)
    assert_match(/Acme/, response.body)
    assert_match(/Staff Platform Engineer/, response.body)
    assert_match(/Managed in Carnelian/, response.body)
    assert_select "nav[aria-label=Employment] a", text: "Outreach"
  end

  test "opportunity detail renders primary contact from SoT" do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
    opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "Staff Platform Engineer",
      stage: "screening", source: "manual", primary_contact: contact
    )
    get employment_outreach_opportunity_path(opp)
    assert_response :success
    assert_match(/Staff Platform Engineer/, response.body)
    assert_match(/Threads \(provenance\)/, response.body)
    assert_match(/Alex Kim/, response.body)
    assert_match(/screening/, response.body)
  end

  test "contact surface lists linked opportunities from SoT" do
    contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
    opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "Staff Platform Engineer",
      stage: "screening", source: "manual", primary_contact: contact
    )
    get employment_outreach_contact_path(contact)
    assert_response :success
    assert_match(/recruiter/, response.body)
    assert_match(/Linked opportunities/, response.body)
    assert_match(/Acme/, response.body)
    assert_select "a[href=?]", employment_outreach_opportunity_path(opp)
  end

  test "blank log inbound re-renders with alert errors" do
    post employment_outreach_inbound_path, params: { inbound: { full_name: "", email: "", company_name: "" } }
    assert_response :unprocessable_entity
    assert_match(/Could not log inbound/, response.body)
    assert_select "[role=alert]"
    assert_equal 0, Employment::OutreachContact.count
    assert_equal 0, Employment::OutreachOpportunity.count
  end

  test "valid log inbound creates contact and opportunity" do
    assert_difference -> { Employment::OutreachContact.count } => 1,
      -> { Employment::OutreachOpportunity.count } => 1 do
      post employment_outreach_inbound_path, params: {
        inbound: {
          full_name: "Alex Kim", email: "alex@agency.example",
          contact_kind: "recruiter", contact_company: "Agency X",
          company_name: "Acme", role_title: "Staff Platform Engineer",
          stage: "inbound_new", location: "SF"
        }
      }
    end
    opp = Employment::OutreachOpportunity.last
    assert_redirected_to employment_outreach_path
    assert_equal "manual", opp.source
    assert_equal "alex@agency.example", opp.primary_contact.email
  end
end
