class CreateConferenceConnections < ActiveRecord::Migration[8.1]
  def change
    create_table :conference_connections, id: :uuid do |t|
      t.references :conference_event, null: false, foreign_key: true, type: :uuid
      t.string :name, null: false
      t.string :company
      t.string :profile_url
      t.string :relationship_notes
      t.string :cadence, null: false, default: "monthly"
      t.datetime :last_touched_at
      t.datetime :next_touch_due

      t.timestamps
    end
  end
end
