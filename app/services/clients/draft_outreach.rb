# frozen_string_literal: true

module Clients
  class DraftOutreach
    def call(lead, channel:, subject:, body:)
      lead.outreach_drafts.create!(
        channel: channel,
        subject: subject,
        body: body,
        review_status: "pending_frontier"
      )
    end
  end
end
