# frozen_string_literal: true

module Employment
  class ApplyAssistExtract
    def call(assist, extract)
      package = AtsPromptPackage.new(extract).call
      assist.update!(
        ats_provider: extract.ats_provider,
        canonical_url: extract.canonical_url,
        company_name: extract.company_name,
        role_title: extract.role_title,
        jd_text: extract.jd_text,
        questions: Array(extract.questions),
        prompt_package: package,
        hydrated_at: Time.current,
        status: "ready",
        error_message: nil
      )
      assist
    end
  end
end
