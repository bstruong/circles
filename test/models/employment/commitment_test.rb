# frozen_string_literal: true

require "test_helper"

class Employment::CommitmentTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "alex@c.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: @contact
    )
  end

  test "validates enums; contact required when contact-owned" do
    self_owned = Employment::Commitment.create!(
      opportunity: @opp, owner_kind: "self", description: "Send intro", due_at: 2.days.from_now
    )
    assert_equal "open", self_owned.status

    missing = Employment::Commitment.new(
      opportunity: @opp, owner_kind: "contact", description: "Reply", due_at: 1.day.from_now
    )
    assert_not missing.valid?
    assert_includes missing.errors[:contact], "can't be blank"

    bad = Employment::Commitment.new(
      opportunity: @opp, owner_kind: "team", description: "x", due_at: Time.current, status: "maybe"
    )
    assert_not bad.valid?
    assert_includes bad.errors[:owner_kind], "is not included in the list"
    assert_includes bad.errors[:status], "is not included in the list"
  end

  test "optional touch link; one open nudge reminder per commitment" do
    c = Employment::Commitment.create!(
      opportunity: @opp, contact: @contact, owner_kind: "contact",
      description: "Intro", due_at: 1.day.from_now
    )
    touch = Employment::OutreachTouch.create!(
      opportunity: @opp, commitment: c, touch_type: "email_sent",
      notes: "Sent", touched_at: Time.current
    )
    assert_equal c, touch.commitment

    first = Employment::OutreachReminder.create!(
      opportunity: @opp, source_commitment: c, title: "Nudge", due_at: Time.current
    )
    assert_raises(ActiveRecord::RecordNotUnique) do
      Employment::OutreachReminder.create!(
        opportunity: @opp, source_commitment: c, title: "Dup", due_at: Time.current
      )
    end
    first.update!(status: "done", completed_at: Time.current)
    again = Employment::OutreachReminder.create!(
      opportunity: @opp, source_commitment: c, title: "Again", due_at: Time.current
    )
    assert_equal c, again.source_commitment
  end
end
