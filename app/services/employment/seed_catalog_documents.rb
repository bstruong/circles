# frozen_string_literal: true

module Employment
  # Idempotent seed of catalog resumes from YAML + config/resumes/.
  class SeedCatalogDocuments
    Result = Data.define(:ok?, :documents, :errors)

    def call
      docs = []
      errors = []

      Resumes.variants.each do |key, meta|
        key = key.to_s
        if (existing = Document.find_by(catalog_key: key))
          docs << existing
          next
        end

        path = Resumes.path_for(key)
        if path.blank? || !File.file?(path)
          errors << "missing file for catalog_key=#{key}"
          next
        end

        upsert = UpsertDocument.new.call(
          io: path.to_s,
          kind: "resume",
          source: "catalog",
          label: meta["label"].presence || key,
          catalog_key: key,
          filename: File.basename(path),
          content_type: "application/pdf"
        )
        unless upsert.ok?
          errors << "#{key}: #{upsert.error}"
          next
        end

        doc = upsert.document
        # Same bytes may already exist as an upload (nil catalog_key) — promote to catalog.
        if doc.catalog_key != key
          doc.update!(
            catalog_key: key,
            source: "catalog",
            label: meta["label"].presence || doc.label
          )
        end
        docs << doc
      end

      Result.new(ok?: errors.empty?, documents: docs, errors: errors)
    end
  end
end
