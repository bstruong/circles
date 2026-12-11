class CreateEmploymentOutreachTouches < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_outreach_touches, id: :uuid do |t|
      t.references :outreach_opportunity, null: false, type: :uuid,
        foreign_key: { to_table: :employment_outreach_opportunities }
      t.references :outreach_contact, null: true, type: :uuid,
        foreign_key: { to_table: :employment_outreach_contacts }
      t.string :touch_type, null: false
      t.text :notes, null: false
      t.datetime :touched_at, null: false

      t.timestamps
    end
  end
end
