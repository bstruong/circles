# frozen_string_literal: true

module Employment
  class BulkUpdateApplicationStatuses
    Result = Data.define(:ok?, :updated, :errors, :error)

    MAX_ITEMS = 25
    ITEM_KEYS = %i[status next_action next_action_at notes].freeze

    def call(updates:)
      return Result.new(ok?: false, updated: [], errors: [], error: "updates must be an array") unless updates.is_a?(Array)
      return Result.new(ok?: false, updated: [], errors: [], error: "updates must be blank or empty") if updates.empty?
      return Result.new(ok?: false, updated: [], errors: [], error: "max #{MAX_ITEMS} items per batch") if updates.size > MAX_ITEMS

      updated = []
      errors = []

      updates.each_with_index do |raw, index|
        attrs = raw.to_h.transform_keys(&:to_sym)
        id = attrs[:id].presence
        if id.blank?
          errors << { index: index, error: "id can't be blank", code: "blank_id" }
          next
        end

        app = Application.find_by(id: id)
        if app.nil?
          errors << { index: index, error: "Application not found", code: "not_found" }
          next
        end

        slice = attrs.slice(*ITEM_KEYS).compact
        result = UpdateApplication.new.call(app, slice)
        if result.ok?
          updated << result.application
        else
          errors << { index: index, error: result.error }
        end
      end

      Result.new(ok?: updated.any? && errors.empty?, updated: updated, errors: errors, error: nil)
    end
  end
end
