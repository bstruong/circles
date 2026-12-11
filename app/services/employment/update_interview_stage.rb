# frozen_string_literal: true

module Employment
  # Narrow interview stage patch for MCP — never deletes.
  class UpdateInterviewStage
    Result = Data.define(:ok?, :stage, :error)

    ALLOWED = %i[status scheduled_at outcome notes interviewer_contact_id label].freeze

    def call(stage, attrs)
      h = attrs.to_h.symbolize_keys.slice(*ALLOWED)
      h[:scheduled_at] = Time.zone.parse(h[:scheduled_at].to_s) if h[:scheduled_at].present?
      stage.assign_attributes(h)
      return Result.new(ok?: true, stage: stage, error: nil) if stage.save

      Result.new(ok?: false, stage: stage, error: stage.errors.full_messages.to_sentence)
    end
  end
end
