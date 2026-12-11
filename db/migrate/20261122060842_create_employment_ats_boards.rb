class CreateEmploymentAtsBoards < ActiveRecord::Migration[8.1]
  def change
    create_table :ats_boards, id: :uuid do |t|
      t.string :name, null: false
      t.string :ats, null: false
      t.string :board_token
      t.boolean :enabled, null: false, default: true

      t.timestamps
    end
  end
end
