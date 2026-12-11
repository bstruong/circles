class CreateEmploymentAtsAssists < ActiveRecord::Migration[8.1]
  def change
    create_table :ats_assists, id: :uuid do |t|
      t.string :source_url, null: false
      t.string :canonical_url
      t.string :ats_provider
      t.string :company_name
      t.string :role_title
      t.references :job, type: :uuid, null: true, foreign_key: { on_delete: :nullify }
      t.string :status, null: false, default: "pending"
      t.text :jd_text
      t.jsonb :questions, null: false, default: []
      t.text :prompt_package
      t.jsonb :raw_extract
      t.text :error_message
      t.datetime :hydrated_at

      t.timestamps
    end

    add_index :ats_assists, :status
    add_index :ats_assists, :canonical_url, unique: true, where: "canonical_url IS NOT NULL"
  end
end
