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
      # Explicit default: optional `lead` stays in STAGES; create default is inbound_new.
      opp.stage = h[:stage].presence || "inbound_new"
      return Result.new(ok?: true, opportunity: opp, error: nil) if opp.save

      Result.new(ok?: false, opportunity: opp, error: opp.errors.full_messages.to_sentence)
    end
  end
end
