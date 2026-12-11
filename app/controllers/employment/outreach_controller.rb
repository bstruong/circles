# frozen_string_literal: true

class Employment::OutreachController < ApplicationController
  def index
    @opportunities = Employment::OutreachOpportunity.open
      .includes(:primary_contact)
      .order(Arel.sql("next_reminder_at ASC NULLS LAST"), last_touched_at: :desc)
      .limit(50)
    @open_count = Employment::OutreachOpportunity.open.count
    # Reminders / ingests stay empty until P2 / P3.
    @overdue_count, @ingest_count = 0, 0
    @reminders = []
    @ingests = []
  end
end
