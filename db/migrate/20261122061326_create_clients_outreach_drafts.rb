class CreateClientsOutreachDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :lead_outreach_drafts, id: :uuid do |t|
      t.references :client_lead, null: false, foreign_key: true, type: :uuid
      t.string :channel, null: false
      t.string :subject
      t.text :body
      t.string :review_status, null: false, default: "pending_frontier"

      t.timestamps
    end
  end
end
