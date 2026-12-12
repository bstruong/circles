# frozen_string_literal: true

require "test_helper"

class Employment::OutreachOpportunityTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim", email: "alex@agency.example",
      contact_kind: "recruiter", company_name: "Agency X"
    )
  end

  test "requires company role source and contact" do
    o = Employment::OutreachOpportunity.new
    assert_not o.valid?
    assert_includes o.errors[:company_name], "can't be blank"
    assert_includes o.errors[:role_title], "can't be blank"
    assert_includes o.errors[:source], "can't be blank"
    assert o.errors[:primary_contact].any?
  end

  test "valid opportunity defaults stage and last_touched_at" do
    o = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "Staff Platform Engineer",
      source: "email", primary_contact: @contact
    )
    assert_equal "inbound_new", o.stage
    assert_not_nil o.last_touched_at
  end

  test "stages include lead before inbound_new and converted in CLOSED" do
    stages = Employment::OutreachOpportunity::STAGES
    assert_includes stages, "lead"
    assert_includes stages, "converted"
    assert_operator stages.index("lead"), :<, stages.index("inbound_new")
    assert_includes Employment::OutreachOpportunity::CLOSED, "converted"
  end

  test "lead remains a valid optional stage" do
    o = Employment::OutreachOpportunity.create!(
      company_name: "OptLead", role_title: "SE", stage: "lead",
      source: "manual", primary_contact: @contact
    )
    assert_equal "lead", o.stage
  end

  test "rejects bad stage source jd_url; open excludes closed and converted" do
    bad = Employment::OutreachOpportunity.new(
      company_name: "A", role_title: "R", stage: "inbox", source: "linkedin",
      jd_url: "nope", primary_contact: @contact
    )
    assert_not bad.valid?
    assert_includes bad.errors[:stage], "is not included in the list"
    assert_includes bad.errors[:source], "is not included in the list"
    assert_includes bad.errors[:jd_url], "must be http(s)"

    open = Employment::OutreachOpportunity.create!(
      company_name: "B", role_title: "R", source: "manual", primary_contact: @contact
    )
    lead = Employment::OutreachOpportunity.create!(
      company_name: "LeadCo", role_title: "R", stage: "lead",
      source: "manual", primary_contact: @contact
    )
    closed = Employment::OutreachOpportunity.create!(
      company_name: "C", role_title: "R", stage: "closed_ghosted",
      source: "other", primary_contact: @contact
    )
    converted = Employment::OutreachOpportunity.create!(
      company_name: "D", role_title: "R", stage: "converted",
      source: "other", primary_contact: @contact
    )
    assert_includes Employment::OutreachOpportunity.open, open
    assert_includes Employment::OutreachOpportunity.open, lead
    assert_not_includes Employment::OutreachOpportunity.open, closed
    assert_not_includes Employment::OutreachOpportunity.open, converted
  end
end
