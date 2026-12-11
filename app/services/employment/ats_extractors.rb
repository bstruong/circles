# frozen_string_literal: true

module Employment
  module AtsExtractors
    PROVIDERS = %w[ashby gem greenhouse lever].freeze

    module_function

    def normalize(payload, fallback_url:)
      provider = payload["ats_provider"].to_s
      raise ArgumentError, "unsupported provider #{provider}" unless PROVIDERS.include?(provider)

      jd = payload["jd_text"].to_s.strip
      raise ArgumentError, "#{provider}: empty job description" if jd.blank?

      title = payload["role_title"].to_s.strip.presence
      company = payload["company_name"].to_s.strip.presence
      scraped = Array(payload["questions"]).filter_map { |q|
        label = q.is_a?(Hash) ? (q["label"] || q[:label]).to_s.strip : q.to_s.strip
        next if label.blank? || label.length > 200
        row = { "label" => label }
        if q.is_a?(Hash)
          row["required"] = true if q["required"] || q[:required]
          itype = (q["input_type"] || q[:input_type]).to_s.strip.presence
          row["input_type"] = itype if itype
          id = (q["id"] || q[:id]).to_s.strip.presence
          row["id"] = id if id
        end
        row
      }
      filtered = AtsQuestionFilter.new.call(scraped, company_name: company)

      Struct.new(
        :ats_provider, :canonical_url, :company_name, :role_title, :jd_text, :questions, :omitted_questions,
        keyword_init: true
      ).new(
        ats_provider: provider,
        canonical_url: payload["canonical_url"].presence || fallback_url,
        company_name: company,
        role_title: title,
        jd_text: jd,
        questions: filtered.kept,
        omitted_questions: filtered.omitted
      )
    end
  end
end
