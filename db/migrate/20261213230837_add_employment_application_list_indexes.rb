# frozen_string_literal: true

class AddEmploymentApplicationListIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :employment_applications, :created_at
    add_index :employment_applications, :updated_at
  end
end
