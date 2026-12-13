# frozen_string_literal: true

class AddEmploymentApplicationExactFilterIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :employment_applications, :source
    add_index :employment_applications, :ats_provider
  end
end
