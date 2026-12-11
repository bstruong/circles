class CreateConferenceEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :conference_events, id: :uuid do |t|
      t.string :name, null: false
      t.date :starts_on
      t.string :location

      t.timestamps
    end
  end
end
