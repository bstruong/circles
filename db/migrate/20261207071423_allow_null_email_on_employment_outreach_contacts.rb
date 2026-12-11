# frozen_string_literal: true

class AllowNullEmailOnEmploymentOutreachContacts < ActiveRecord::Migration[8.1]
  def change
    change_column_null :employment_outreach_contacts, :email, true
  end
end
