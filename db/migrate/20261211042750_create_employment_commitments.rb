class CreateEmploymentCommitments < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_commitments, id: :uuid do |t|
      t.references :outreach_opportunity, null: false, type: :uuid,
        foreign_key: { to_table: :employment_outreach_opportunities }
      t.references :outreach_contact, null: true, type: :uuid,
        foreign_key: { to_table: :employment_outreach_contacts }
      t.string :owner_kind, null: false
      t.text :description, null: false
      t.datetime :due_at, null: false
      t.string :status, null: false, default: "open"
      t.timestamps
    end
    add_index :employment_commitments, :status
    add_index :employment_commitments, :due_at

    add_reference :employment_outreach_touches, :commitment, type: :uuid, null: true,
      foreign_key: { to_table: :employment_commitments }
    add_reference :employment_outreach_reminders, :source_commitment, type: :uuid, null: true,
      foreign_key: { to_table: :employment_commitments }, index: false
    add_index :employment_outreach_reminders, :source_commitment_id, unique: true,
      where: "source_commitment_id IS NOT NULL AND status IN ('pending', 'snoozed')",
      name: "index_reminders_one_open_nudge_per_commitment"
  end
end
