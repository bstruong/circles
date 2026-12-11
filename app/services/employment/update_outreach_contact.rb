# frozen_string_literal: true

module Employment
  # Narrow contact patch for MCP/UI — never deletes.
  class UpdateOutreachContact
    Result = Data.define(:ok?, :contact, :error)

    ALLOWED = %i[full_name email contact_kind company_name linkedin_url notes].freeze

    def call(contact, attrs)
      h = attrs.to_h.symbolize_keys.slice(*ALLOWED)
      contact.assign_attributes(h)
      contact.last_touched_at = Time.current
      return Result.new(ok?: true, contact: contact, error: nil) if contact.save

      Result.new(ok?: false, contact: contact, error: contact.errors.full_messages.to_sentence)
    end
  end
end
