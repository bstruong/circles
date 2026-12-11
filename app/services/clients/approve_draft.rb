# frozen_string_literal: true

module Clients
  # Human approve/reject only — never auto-send.
  class ApproveDraft
    def call(draft, status:)
      raise ArgumentError, "invalid status" unless %w[approved rejected].include?(status)

      draft.update!(review_status: status)
      draft
    end
  end
end
