# frozen_string_literal: true

module Employment
  class UpdateApplication
    Result = Data.define(:ok?, :application, :error)

    ALLOWED = %i[
      company_name role_title jd_url ats_provider status source
      applied_on next_action_at next_action location salary_note notes
      outreach_opportunity_id
    ].freeze

    def call(application, attrs)
      application.assign_attributes(attrs.to_h.symbolize_keys.slice(*ALLOWED))
      if application.status == "applied" && application.applied_on.blank?
        application.applied_on = Date.current
      end
      application.last_touched_at = Time.current
      return Result.new(ok?: false, application: application, error: application.errors.full_messages.to_sentence) unless application.save

      Result.new(ok?: true, application: application, error: nil)
    end
  end
end
