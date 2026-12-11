# frozen_string_literal: true

# Applications (and other Circles models) use UUID PKs; the stock Active Storage
# install used bigint record_id, so eager-load joins miss attachments and the UI
# falls back to the literal cover_variant "upload".
class FixActiveStorageAttachmentsRecordIdToUuid < ActiveRecord::Migration[8.1]
  def up
    remove_index :active_storage_attachments,
                 name: "index_active_storage_attachments_uniqueness"

    add_column :active_storage_attachments, :record_uuid, :uuid

    # Map mangled bigint (UUID hex prefix) back to employment_applications.id
    execute <<~SQL
      UPDATE active_storage_attachments AS att
      SET record_uuid = app.id
      FROM employment_applications AS app
      WHERE att.record_type = 'Employment::Application'
        AND app.id::text LIKE att.record_id::text || '%'
    SQL

    remove_column :active_storage_attachments, :record_id
    rename_column :active_storage_attachments, :record_uuid, :record_id
    change_column_null :active_storage_attachments, :record_id, false

    add_index :active_storage_attachments,
              [ :record_type, :record_id, :name, :blob_id ],
              unique: true,
              name: "index_active_storage_attachments_uniqueness"
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
