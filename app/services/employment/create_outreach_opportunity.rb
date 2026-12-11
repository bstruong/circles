# frozen_string_literal: true

module Employment
  class CreateOutreachOpportunity
    Result = Data.define(:ok?, :opportunity, :error)

    def call(attrs)
      h = attrs.to_h.symbolize_keys
      opp = OutreachOpportunity.new(h.slice(
        :company_name, :role_title, :stage, :source, :primary_contact_id,
        :location, :salary_note, :jd_url, :notes
      ))
      opp.source = opp.source.presence || "manual"
      # Use attrs (not model) so DB/schema default inbound_new cannot win when omitted.
      opp.stage = h[:stage].presence || "lead"
      return Result.new(ok?: true, opportunity: opp, error: nil) if opp.save

      Result.new(ok?: false, opportunity: opp, error: opp.errors.full_messages.to_sentence)
    end
  end
end
