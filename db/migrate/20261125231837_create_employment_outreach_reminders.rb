class CreateEmploymentOutreachReminders < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_outreach_reminders, id: :uuid do |t|
      t.references :outreach_opportunity, null: false, type: :uuid,
        foreign_key: { to_table: :employment_outreach_opportunities }
      t.string :title, null: false
      t.datetime :due_at, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :snooze_until
      t.datetime :completed_at
      t.text :notes

      t.timestamps
    end

    add_index :employment_outreach_reminders, :status
    add_index :employment_outreach_reminders, :due_at
  end
end
