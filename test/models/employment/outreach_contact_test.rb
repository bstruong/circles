# frozen_string_literal: true

require "test_helper"

class Employment::OutreachContactTest < ActiveSupport::TestCase
  test "requires core fields and rejects blank email when not optional" do
    c = Employment::OutreachContact.new
    assert_not c.valid?
    %i[full_name email contact_kind company_name].each do |attr|
      assert_includes c.errors[attr], "can't be blank"
    end
  end

  test "valid contact defaults last_touched_at and normalizes email" do
    c = Employment::OutreachContact.create!(
      full_name: "Alex Kim",
      email: " Alex@Agency.Example ",
      contact_kind: "recruiter",
      company_name: "Agency X"
    )
    assert_equal "alex@agency.example", c.email
    assert_not_nil c.last_touched_at
  end

  test "rejects bad kind linkedin and duplicate email" do
    Employment::OutreachContact.create!(
      full_name: "A", email: "a@x.com", contact_kind: "recruiter", company_name: "X"
    )
    bad = Employment::OutreachContact.new(
      full_name: "B", email: "A@X.com", contact_kind: "boss",
      company_name: "Y", linkedin_url: "not-a-url"
    )
    assert_not bad.valid?
    assert_includes bad.errors[:contact_kind], "is not included in the list"
    assert_includes bad.errors[:linkedin_url], "must be http(s)"
    assert_includes bad.errors[:email], "has already been taken"
  end

  test "allows blank email for kind other" do
    a = Employment::OutreachContact.create!(
      full_name: "No Mail A", contact_kind: "other", company_name: "X"
    )
    b = Employment::OutreachContact.create!(
      full_name: "No Mail B", contact_kind: "other", company_name: "Y"
    )
    assert_nil a.email
    assert_nil b.email
  end

  test "allows blank email when linkedin_url present (shared InMail)" do
    a = Employment::OutreachContact.create!(
      full_name: "LI Recruiter A",
      contact_kind: "recruiter",
      company_name: "Staffing",
      linkedin_url: "https://www.linkedin.com/in/recruiter-a"
    )
    b = Employment::OutreachContact.create!(
      full_name: "LI Recruiter B",
      contact_kind: "recruiter",
      company_name: "Staffing",
      linkedin_url: "https://www.linkedin.com/in/recruiter-b"
    )
    assert_nil a.email
    assert_nil b.email
  end

  test "still requires email for recruiter without linkedin" do
    c = Employment::OutreachContact.new(
      full_name: "Needs Email", contact_kind: "recruiter", company_name: "X"
    )
    assert_not c.valid?
    assert_includes c.errors[:email], "can't be blank"
  end
end
