class CreateClientsLeads < ActiveRecord::Migration[8.1]
  def change
    create_table :client_leads, id: :uuid do |t|
      t.string :name, null: false
      t.string :company
      t.string :source
      t.string :stage, null: false, default: "new"
      t.text :need_notes
      t.datetime :last_touched_at

      t.timestamps
    end
  end
end
