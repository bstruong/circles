class AddTriageFieldsToJobs < ActiveRecord::Migration[8.1]
  def change
    add_column :jobs, :location, :string
    add_column :jobs, :url, :string
    add_column :jobs, :description, :text
    add_column :jobs, :rationale, :text
    add_column :jobs, :remote, :boolean, null: false, default: false
    add_column :jobs, :last_seen_at, :datetime
  end
end
