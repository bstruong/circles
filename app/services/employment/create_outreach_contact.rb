# frozen_string_literal: true

module Employment
  class CreateOutreachContact
    Result = Data.define(:ok?, :contact, :error)

    def call(attrs)
      contact = OutreachContact.new(attrs.to_h.symbolize_keys.slice(
        :full_name, :email, :contact_kind, :company_name, :linkedin_url, :notes
      ))
      return Result.new(ok?: true, contact: contact, error: nil) if contact.save

      Result.new(ok?: false, contact: contact, error: contact.errors.full_messages.to_sentence)
    end
  end
end
