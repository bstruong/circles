# frozen_string_literal: true

class AddOutreachOpportunityIdToEmploymentApplications < ActiveRecord::Migration[8.1]
  def change
    add_reference :employment_applications, :outreach_opportunity,
      type: :uuid,
      null: true,
      foreign_key: { to_table: :employment_outreach_opportunities },
      index: true
  end
end
