class CreateEmploymentDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_documents, id: :uuid do |t|
      t.string :kind, null: false
      t.string :label, null: false
      t.string :fingerprint, null: false
      t.string :source, null: false
      t.string :catalog_key
      t.jsonb :metadata, null: false, default: {}

      t.timestamps
    end
    add_index :employment_documents, :fingerprint, unique: true
    add_index :employment_documents, :catalog_key, unique: true, where: "catalog_key IS NOT NULL"
    add_index :employment_documents, :kind
  end
end
