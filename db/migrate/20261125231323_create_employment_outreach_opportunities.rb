class CreateEmploymentOutreachOpportunities < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_outreach_opportunities, id: :uuid do |t|
      t.string :company_name, null: false
      t.string :role_title, null: false
      t.string :stage, null: false, default: "inbound_new"
      t.string :source, null: false
      t.references :primary_contact, null: false, type: :uuid,
        foreign_key: { to_table: :employment_outreach_contacts }
      t.string :location
      t.string :salary_note
      t.string :jd_url
      t.text :notes
      t.datetime :next_reminder_at
      t.datetime :last_touched_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.datetime :closed_at

      t.timestamps
    end

    add_index :employment_outreach_opportunities, :stage
  end
end
