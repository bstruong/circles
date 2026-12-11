# frozen_string_literal: true

require "test_helper"

class Employment::OutreachTouchTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex@x.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: @contact
    )
  end

  test "requires opportunity type notes touched_at" do
    t = Employment::OutreachTouch.new
    assert_not t.valid?
    assert_includes t.errors[:touch_type], "can't be blank"
    assert_includes t.errors[:notes], "can't be blank"
    assert_includes t.errors[:touched_at], "can't be blank"
    assert t.errors[:opportunity].any?
  end

  test "valid touch with optional contact; rejects bad type" do
    ok = Employment::OutreachTouch.create!(
      opportunity: @opp, touch_type: "email_received", notes: "Intro", touched_at: Time.current
    )
    assert_nil ok.contact

    bad = Employment::OutreachTouch.new(
      opportunity: @opp, contact: @contact, touch_type: "zoom",
      notes: "x", touched_at: Time.current
    )
    assert_not bad.valid?
    assert_includes bad.errors[:touch_type], "is not included in the list"
  end
end
