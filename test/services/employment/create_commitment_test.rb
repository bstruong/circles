# frozen_string_literal: true

require "test_helper"

class Employment::CreateCommitmentTest < ActiveSupport::TestCase
  setup do
    @contact = Employment::OutreachContact.create!(
      full_name: "Alex", email: "a-cmt@r.example", contact_kind: "recruiter", company_name: "X"
    )
    @opp = Employment::OutreachOpportunity.create!(
      company_name: "Acme", role_title: "SE", source: "email", primary_contact: @contact
    )
  end

  test "creates open self-owned without cadence; contact-owned + blank due_at" do
    due = 3.days.from_now.change(usec: 0)
    rem = @opp.reminders.count
    nxt = @opp.next_reminder_at
    r = Employment::CreateCommitment.new.call(
      @opp, owner_kind: "self", description: "Send intro", due_at: due.iso8601
    )
    assert r.ok?, r.error
    assert_equal [ "open", due, nil ], [ r.commitment.status, r.commitment.due_at, r.commitment.outreach_contact_id ]
    assert_equal [ nxt, rem ], [ @opp.reload.next_reminder_at, @opp.reminders.count ]

    miss = Employment::CreateCommitment.new.call(
      @opp, owner_kind: "contact", description: "Reply", due_at: 1.day.from_now.iso8601
    )
    assert_not miss.ok?
    assert_match(/contact/i, miss.error)

    ok = Employment::CreateCommitment.new.call(
      @opp, { "owner_kind" => "contact", "description" => "Intro",
              "due_at" => 1.day.from_now.iso8601, "contact_id" => @contact.id }
    )
    assert ok.ok?, ok.error
    assert_equal @contact.id, ok.commitment.outreach_contact_id

    blank = Employment::CreateCommitment.new.call(@opp, owner_kind: "self", description: "x", due_at: nil)
    assert_not blank.ok?
    assert_match(/due_at/i, blank.error)
  end
end
