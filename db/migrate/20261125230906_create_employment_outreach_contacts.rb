class CreateEmploymentOutreachContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_outreach_contacts, id: :uuid do |t|
      t.string :full_name, null: false
      t.string :email, null: false
      t.string :contact_kind, null: false
      t.string :company_name, null: false
      t.string :linkedin_url
      t.text :notes
      t.datetime :last_touched_at, null: false, default: -> { "CURRENT_TIMESTAMP" }

      t.timestamps
    end

    add_index :employment_outreach_contacts, "LOWER(email)",
      unique: true, name: "index_employment_outreach_contacts_on_lower_email"
  end
end
