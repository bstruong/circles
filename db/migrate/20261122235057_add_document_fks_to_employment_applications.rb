# frozen_string_literal: true

class AddDocumentFksToEmploymentApplications < ActiveRecord::Migration[8.1]
  def up
    add_reference :employment_applications, :resume_document, type: :uuid, null: true,
      foreign_key: { to_table: :employment_documents, on_delete: :restrict }
    add_reference :employment_applications, :cover_document, type: :uuid, null: true,
      foreign_key: { to_table: :employment_documents, on_delete: :nullify }

    say_with_time "seed catalog + backfill document FKs" do
      seed = Employment::SeedCatalogDocuments.new.call
      raise "catalog seed failed: #{seed.errors.join(', ')}" unless seed.ok?

      Employment::Application.reset_column_information
      Employment::Application.find_each { |app| backfill_app!(app) }
    end
  end

  def down
    remove_reference :employment_applications, :cover_document, foreign_key: true
    remove_reference :employment_applications, :resume_document, foreign_key: true
  end

  private

  def backfill_app!(app)
    resume_id = resolve_doc_id(app, :resume_file, app.resume_variant, "resume")
    cover_id = resolve_doc_id(app, :cover_file, app.cover_variant, "cover")
    updates = {}
    updates[:resume_document_id] = resume_id if resume_id
    updates[:cover_document_id] = cover_id if cover_id
    app.update_columns(updates) if updates.any?
  end

  def resolve_doc_id(app, attachment_name, variant, kind)
    attachment = app.public_send(attachment_name)
    if attachment.attached?
      bytes = attachment.download
      result = Employment::UpsertDocument.new.call(
        io: StringIO.new(bytes),
        kind: kind,
        source: "upload",
        filename: attachment.filename.to_s,
        content_type: attachment.content_type
      )
      raise "upsert failed for #{app.id}/#{kind}: #{result.error}" unless result.ok?

      return result.document.id
    end

    key = variant.to_s
    return nil if key.blank? || key == "upload"

    Employment::Document.find_by(catalog_key: key)&.id
  end
end
