class CreateEmploymentApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_applications, id: :uuid do |t|
      t.string :company_name, null: false
      t.string :role_title, null: false
      t.string :jd_url
      t.string :ats_provider
      t.string :status, null: false, default: "saved"
      t.string :source
      t.string :resume_variant
      t.string :cover_variant
      t.date :applied_on
      t.datetime :last_touched_at
      t.datetime :next_action_at
      t.string :next_action
      t.string :location
      t.string :salary_note
      t.text :notes
      t.references :ats_assist, type: :uuid, null: true, index: false,
        foreign_key: { to_table: :ats_assists, on_delete: :nullify }
      t.references :job, type: :uuid, null: true, foreign_key: { to_table: :jobs, on_delete: :nullify }

      t.timestamps
    end

    add_index :employment_applications, :status
    add_index :employment_applications, :applied_on
    add_index :employment_applications, :jd_url, unique: true, where: "jd_url IS NOT NULL"
    add_index :employment_applications, :ats_assist_id, unique: true, where: "ats_assist_id IS NOT NULL"
  end
end
