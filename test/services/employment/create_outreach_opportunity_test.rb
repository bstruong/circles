# frozen_string_literal: true

require "test_helper"

class Employment::CreateOutreachOpportunityTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
  end

  test "creates opportunity with defaults for stage and source" do
    result = Employment::CreateOutreachOpportunity.new.call(
      company_name: "Acme",
      role_title: "Staff Platform Engineer",
      primary_contact_id: @contact.id
    )
    assert result.ok?, result.error
    assert_equal "inbound_new", result.opportunity.stage
    assert_equal "manual", result.opportunity.source
    assert_equal @contact.id, result.opportunity.primary_contact_id
  end

  test "explicit lead stage is accepted" do
    result = Employment::CreateOutreachOpportunity.new.call(
      company_name: "Acme",
      role_title: "Staff Platform Engineer",
      primary_contact_id: @contact.id,
      stage: "lead"
    )
    assert result.ok?, result.error
    assert_equal "lead", result.opportunity.stage
  end

  test "blank company and role fail with field errors" do
    result = Employment::CreateOutreachOpportunity.new.call(
      company_name: "", role_title: "", primary_contact_id: @contact.id
    )
    assert_not result.ok?
    assert_includes result.opportunity.errors[:company_name], "can't be blank"
    assert_includes result.opportunity.errors[:role_title], "can't be blank"
  end

  test "missing primary contact fails" do
    result = Employment::CreateOutreachOpportunity.new.call(
      company_name: "Acme", role_title: "SSE"
    )
    assert_not result.ok?
    assert result.opportunity.errors[:primary_contact].any?
  end
end
