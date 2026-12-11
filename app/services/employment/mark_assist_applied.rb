# frozen_string_literal: true

module Employment
  class MarkAssistApplied
    Result = Data.define(:ok?, :application, :error)

    def call(assist, resume_variant: nil, cover_variant: nil, resume_file: nil, cover_file: nil)
      return fail!("assist must be ready") unless assist.status == "ready"

      resume_doc, resume_err = resolve_resume(resume_file, resume_variant, assist.role_title)
      return fail!(resume_err) if resume_err

      cover_doc, cover_err = resolve_cover(cover_file, cover_variant)
      return fail!(cover_err) if cover_err

      jd = assist.canonical_url.presence || assist.source_url
      app = Application.find_by(ats_assist_id: assist.id) ||
        (jd.present? ? Application.find_by(jd_url: jd) : nil) ||
        Application.new

      slug = assist.company_name.presence || jd.to_s[%r{://[^/]+/([^/]+)}, 1]
      company = (slug.present? && slug == slug.downcase && !slug.include?(" ")) ? titleize_slug(slug) : slug

      provider = assist.ats_provider.presence_in(Application::PROVIDERS)
      return fail!("ATS provider can't be blank") if assist.ats_provider.blank?
      return fail!("ATS provider is not included in the list") if provider.blank?

      app.assign_attributes(
        company_name: company.presence || "Unknown",
        role_title: assist.role_title.presence || "Unknown",
        jd_url: jd,
        ats_provider: provider,
        ats_assist: assist,
        status: "applied",
        applied_on: Date.current,
        resume_document: resume_doc,
        cover_document: cover_doc,
        last_touched_at: Time.current
      )
      return fail!(app.errors.full_messages.to_sentence) unless app.save

      assist.dismiss!
      Result.new(ok?: true, application: app, error: nil)
    end

    private

    def fail!(msg) = Result.new(ok?: false, application: nil, error: msg)

    def titleize_slug(slug)
      slug.to_s.tr("-_", " ").squeeze(" ").strip.titleize
    end

    def resolve_resume(file, variant, role_title)
      if file.present?
        upsert_upload(file, "resume")
      else
        key = variant.presence || Resumes.suggest_for(role_title)
        return [ nil, "resume required" ] if key.blank?

        doc = ensure_catalog(key)
        doc ? [ doc, nil ] : [ nil, "unknown resume catalog_key=#{key}" ]
      end
    end

    def resolve_cover(file, variant)
      return [ nil, nil ] if file.blank? && variant.blank?
      return upsert_upload(file, "cover") if file.present?

      doc = Document.find_by(catalog_key: variant.to_s)
      doc ? [ doc, nil ] : [ nil, "unknown cover catalog_key=#{variant}" ]
    end

    def upsert_upload(file, kind)
      result = UpsertDocument.new.call(
        io: file.tempfile || file,
        kind: kind,
        source: "upload",
        filename: file.original_filename,
        content_type: file.content_type
      )
      result.ok? ? [ result.document, nil ] : [ nil, result.error ]
    end

    def ensure_catalog(key)
      Document.find_by(catalog_key: key) || begin
        SeedCatalogDocuments.new.call
        Document.find_by(catalog_key: key)
      end
    end
  end
end
