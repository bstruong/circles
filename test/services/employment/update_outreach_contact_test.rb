# frozen_string_literal: true

require "test_helper"

class Employment::UpdateOutreachContactTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex Kim",
      email: "alex-upd@agency.example",
      contact_kind: "recruiter",
      company_name: "Agency X",
      notes: "old"
    )
  end

  test "updates narrow fields including notes" do
    result = Employment::UpdateOutreachContact.new.call(
      @contact,
      full_name: "Alex K.",
      notes: "Met at conf",
      company_name: "Agency Y"
    )
    assert result.ok?, result.error
    assert_equal "Alex K.", result.contact.full_name
    assert_equal "Met at conf", result.contact.notes
    assert_equal "Agency Y", result.contact.company_name
  end

  test "rejects unknown contact_kind" do
    result = Employment::UpdateOutreachContact.new.call(@contact, contact_kind: "boss")
    assert_not result.ok?
    assert_includes result.error, "Contact kind"
  end

  test "ignores non-allowed keys" do
    result = Employment::UpdateOutreachContact.new.call(@contact, id: SecureRandom.uuid, full_name: "Kept Narrow")
    assert result.ok?, result.error
    assert_equal "Kept Narrow", result.contact.full_name
    assert_equal @contact.id, result.contact.id
  end
end
