class AddDismissedAtToAtsAssists < ActiveRecord::Migration[8.1]
  def change
    add_column :ats_assists, :dismissed_at, :datetime
    add_index :ats_assists, :dismissed_at
  end
end
