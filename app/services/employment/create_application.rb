# frozen_string_literal: true

module Employment
  class CreateApplication
    Result = Data.define(:ok?, :application, :error)

    def call(attrs)
      h = attrs.to_h.symbolize_keys
      resume_key = h.delete(:resume_variant)
      cover_key = h.delete(:cover_variant)
      profile = Employment::Profile.load
      app = Application.new(h.slice(
        :company_name, :role_title, :jd_url, :ats_provider, :status, :source,
        :applied_on, :next_action_at, :next_action,
        :location, :salary_note, :notes, :ats_assist_id, :job_id,
        :outreach_opportunity_id
      ))
      app.resume_variant = resume_key
      app.cover_variant = cover_key
      app.status = app.status.presence || "saved"
      app.last_touched_at = Time.current
      if app.status == "applied" && app.applied_on.blank?
        app.applied_on = Date.current
      end
      app.next_action ||= "Follow up"
      app.next_action_at ||= profile.apply_follow_up_days.days.from_now
      link_catalog_docs!(app, resume_key, cover_key)
      if app.resume_document.nil?
        app.errors.add(:resume_variant, resume_key.blank? ? "can't be blank" : "is not a known catalog resume")
        return Result.new(ok?: false, application: app, error: app.errors.full_messages.to_sentence)
      end
      return Result.new(ok?: false, application: app, error: app.errors.full_messages.to_sentence) unless app.save

      Result.new(ok?: true, application: app, error: nil)
    end

    private

    def link_catalog_docs!(app, resume_key, cover_key)
      if resume_key.present? && resume_key != "upload"
        SeedCatalogDocuments.new.call
        app.resume_document = Document.find_by(catalog_key: resume_key)
      end
      if cover_key.present? && cover_key != "upload"
        app.cover_document = Document.find_by(catalog_key: cover_key)
      end
    end
  end
end
