class CreateEmploymentJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :jobs, id: :uuid do |t|
      t.references :ats_board, null: false, foreign_key: true, type: :uuid
      t.string :external_id, null: false
      t.string :title, null: false
      t.string :status, null: false, default: "inbox"
      t.integer :score
      t.string :label
      t.datetime :next_action_at

      t.timestamps
    end
    add_index :jobs, [ :ats_board_id, :external_id ], unique: true
  end
end
