# frozen_string_literal: true

require "test_helper"

class Employment::CreateOutreachContactTest < ActiveSupport::TestCase
  test "creates contact with required fields" do
    result = Employment::CreateOutreachContact.new.call(
      full_name: "Alex Kim",
      email: " Alex@Agency.Example ",
      contact_kind: "recruiter",
      company_name: "Agency X",
      notes: "Inbound via LinkedIn"
    )
    assert result.ok?, result.error
    assert_equal "alex@agency.example", result.contact.email
    assert_equal "recruiter", result.contact.contact_kind
    assert_equal "Inbound via LinkedIn", result.contact.notes
    assert_not_nil result.contact.last_touched_at
  end

  test "blank required fields fail with visible errors" do
    result = Employment::CreateOutreachContact.new.call(
      full_name: "", email: "", contact_kind: "", company_name: ""
    )
    assert_not result.ok?
    %i[full_name email contact_kind company_name].each do |attr|
      assert_includes result.contact.errors[attr], "can't be blank"
    end
  end

  test "blank email ok for kind other" do
    result = Employment::CreateOutreachContact.new.call(
      full_name: "Mystery", contact_kind: "other", company_name: "Unknown"
    )
    assert result.ok?, result.error
    assert_nil result.contact.email
  end
end
