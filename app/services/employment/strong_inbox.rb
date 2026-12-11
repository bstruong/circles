# frozen_string_literal: true

module Employment
  class StrongInbox
    def call
      Job.strong_or_maybe.where(status: "inbox").includes(:ats_board).order(score: :desc, created_at: :desc)
    end
  end
end
