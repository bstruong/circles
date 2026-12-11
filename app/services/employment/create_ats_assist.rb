# frozen_string_literal: true

module Employment
  class CreateAtsAssist
    Result = Data.define(:ok?, :assist, :error)

    def call(raw_url:)
      parsed = AtsUrl.parse(raw_url)
      return Result.new(ok?: false, assist: nil, error: parsed.error) unless parsed.ok?

      existing = find_same_url(parsed.url)
      if existing
        others = AtsAssist.pending_or_hydrating.where.not(id: existing.id)
        return Result.new(ok?: false, assist: nil, error: "finish the in-flight assist first") if others.exists?

        # One row per job URL (unique canonical_url). Re-queue resets hydrate fields.
        AtsAssist.where(source_url: parsed.url).or(AtsAssist.where(canonical_url: parsed.url))
          .where.not(id: existing.id).destroy_all
        existing.update!(
          source_url: parsed.url,
          ats_provider: parsed.provider,
          status: "pending",
          error_message: nil,
          company_name: nil,
          role_title: nil,
          jd_text: nil,
          questions: [],
          prompt_package: nil,
          raw_extract: nil,
          hydrated_at: nil
        )
        return Result.new(ok?: true, assist: existing, error: nil)
      end

      if AtsAssist.pending_or_hydrating.exists?
        return Result.new(ok?: false, assist: nil, error: "finish the in-flight assist first")
      end

      assist = AtsAssist.create!(
        source_url: parsed.url,
        ats_provider: parsed.provider,
        status: "pending"
      )
      Result.new(ok?: true, assist: assist, error: nil)
    end

    private

    def find_same_url(url)
      AtsAssist.find_by(canonical_url: url) || AtsAssist.find_by(source_url: url)
    end
  end
end
