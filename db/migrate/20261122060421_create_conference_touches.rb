class CreateConferenceTouches < ActiveRecord::Migration[8.1]
  def change
    create_table :conference_touches, id: :uuid do |t|
      t.references :conference_connection, null: false, foreign_key: true, type: :uuid
      t.string :touch_type, null: false
      t.text :notes

      t.timestamps
    end
  end
end
