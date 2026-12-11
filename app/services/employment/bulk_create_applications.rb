# frozen_string_literal: true

module Employment
  class BulkCreateApplications
    Result = Data.define(:ok?, :created, :errors, :error)

    MAX_ITEMS = 25

    def call(applications:)
      return Result.new(ok?: false, created: [], errors: [], error: "applications must be blank or empty") if applications.is_a?(Array) && applications.empty?
      return Result.new(ok?: false, created: [], errors: [], error: "applications must be an array") unless applications.is_a?(Array)
      return Result.new(ok?: false, created: [], errors: [], error: "max #{MAX_ITEMS} items per batch") if applications.size > MAX_ITEMS

      # Check for same-batch duplicate non-blank jd_url before any writes
      jd_urls = applications.filter_map { |a| a[:jd_url]&.to_s&.strip if a[:jd_url]&.to_s&.strip&.present? }
      if jd_urls.size != jd_urls.uniq.size
        return Result.new(ok?: false, created: [], errors: [], error: "duplicate jd_url within batch")
      end

      created = []
      errors = []

      applications.each_with_index do |attrs, index|
        begin
          if attrs[:jd_url].to_s.strip.blank?
            errors << { index: index, error: "jd_url can't be blank", code: "blank_jd_url" }
            next
          end
          result = CreateApplication.new.call(attrs)
          if result.ok?
            created << result.application
          else
            code = detect_duplicate_jd_url?(attrs, result)
            errors << { index: index, error: result.error, code: code }
          end
        rescue ActiveRecord::RecordNotUnique
          errors << { index: index, error: "duplicate jd_url", code: "duplicate_jd_url" }
        end
      end

      Result.new(
        ok?: created.any? && errors.empty?,
        created: created,
        errors: errors,
        error: errors.any? ? "some applications failed" : nil
      )
    end

    private

    def detect_duplicate_jd_url?(attrs, create_result)
      jd_url = attrs[:jd_url]&.to_s&.strip
      return nil if jd_url.blank?
      return "duplicate_jd_url" if Employment::Application.where(jd_url: jd_url).exists?
      nil
    end
  end
end
