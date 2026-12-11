# frozen_string_literal: true

require "json"

module Employment
  class AtsHydrate
    def apply_json!(assist, json)
      payload = JSON.parse(json)
      extract = AtsExtractors.normalize(payload, fallback_url: assist.source_url)
      ApplyAssistExtract.new.call(assist, extract)
    rescue JSON::ParserError, ArgumentError, ActiveRecord::RecordInvalid => e
      mark_failed!(assist, e.message)
      raise
    end

    def mark_failed!(assist, message)
      assist.update!(status: "failed", error_message: message.to_s.truncate(500))
      assist
    end
  end
end
