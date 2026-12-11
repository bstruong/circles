# frozen_string_literal: true

module Employment
  # Keeps only draft-worthy application questions for the Gemini prompt.
  class AtsQuestionFilter
    CONTACT = /\A(?:(?:full\s+)?name|first\s+name|last\s+name|email(?:\s+address)?|phone(?:\s+number)?|mobile|city|location|address|country|state|zip(?:\s*code)?|postal\s*code)\z/i
    FILE_LABEL = /\A(?:resume|cv|cover\s+letter)\z/i
    EEO = /\b(gender|race|ethnicity|veteran|disability|hispanic|latino|eeo|equal\s+opportunity|protected\s+veteran)\b/i
    WHY = /
      \bwhy\b.*\b(work|join|us|here|company|team|role|position|job)\b|
      \bwhat\s+(draws|attracts|interests)\s+you\b|
      \bmotivation\b|
      \btell\s+us\s+(about\s+yourself|why)\b
    /ix
    ANSWERABLE = %w[text textarea url email tel select select-one].freeze

    Result = Data.define(:kept, :omitted)

    def call(questions, company_name: nil)
      kept, omitted = [], []
      Array(questions).each do |q|
        row = normalize_row(q)
        next if row["label"].blank?

        reason = decide(row, company_name)
        if reason
          kept << row.merge("keep_reason" => reason)
        else
          omitted << row["label"]
        end
      end
      Result.new(kept: kept, omitted: omitted)
    end

    private

    def normalize_row(q)
      return { "label" => q.to_s.strip } unless q.is_a?(Hash)

      {
        "label" => (q["label"] || q[:label]).to_s.strip,
        "required" => !!(q["required"] || q[:required]),
        "input_type" => (q["input_type"] || q[:input_type]).to_s.strip.presence,
        "id" => (q["id"] || q[:id]).to_s.strip.presence
      }.compact
    end

    def decide(row, company_name)
      label = row["label"].sub(/\s*\*\s*\z/, "").strip
      id = row["id"].to_s
      itype = row["input_type"].to_s.downcase

      return nil if id.match?(/_systemfield_(name|email)/i)
      return nil if label.match?(CONTACT)
      return nil if itype == "file" || (label.match?(FILE_LABEL) && itype != "textarea" && itype != "text")
      return nil if label.match?(EEO)
      return "why_company" if why?(label, company_name)
      return "required" if row["required"] && answerable?(itype)

      nil
    end

    def why?(label, company_name)
      return true if label.match?(WHY)
      return true if label.match?(/\bcover\s+letter\b/i) # text only already gated
      return false if company_name.blank?

      token = company_name.to_s.gsub(/[-_]/, " ").strip
      return false if token.length < 2

      label.match?(/\bwhy\b/i) && label.downcase.include?(token.downcase)
    end

    def answerable?(itype)
      itype.blank? || ANSWERABLE.include?(itype)
    end
  end
end
