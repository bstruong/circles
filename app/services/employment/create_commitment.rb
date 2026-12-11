# frozen_string_literal: true

module Employment
  class CreateCommitment
    Result = Data.define(:ok?, :commitment, :error)

    def call(opportunity, attrs = {}, **kwargs)
      h = attrs.to_h.merge(kwargs).transform_keys { |k| k.to_sym }
      owner_kind, description, contact_id = h[:owner_kind].to_s, h[:description], h[:contact_id]
      due = parse_due_at(h[:due_at])
      return fail_r("due_at can't be blank") if due.nil?
      return fail_r("owner_kind is not included in the list") unless Commitment::OWNER_KINDS.include?(owner_kind)
      if owner_kind == "contact"
        return fail_r("contact can't be blank") if contact_id.blank?
        return fail_r("OutreachContact not found") unless OutreachContact.exists?(id: contact_id)
      end
      c = opportunity.commitments.create!(
        owner_kind:, description: description.to_s, due_at: due, status: "open",
        outreach_contact_id: contact_id.presence
      )
      Result.new(ok?: true, commitment: c, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, commitment: e.record, error: e.record.errors.full_messages.to_sentence)
    end

    private

    def fail_r(msg) = Result.new(ok?: false, commitment: nil, error: msg)

    def parse_due_at(value)
      return nil if value.blank?
      Time.iso8601(value.to_s)
    rescue ArgumentError
      Time.zone.parse(value.to_s)
    end
  end
end
