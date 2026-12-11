class CreateClientsTouches < ActiveRecord::Migration[8.1]
  def change
    create_table :lead_touches, id: :uuid do |t|
      t.references :client_lead, null: false, foreign_key: true, type: :uuid
      t.string :touch_type, null: false
      t.text :notes

      t.timestamps
    end
  end
end
