# frozen_string_literal: true

module Employment
  # One-click Extract: ensure assist exists, enqueue Playwright + prompt job.
  class RunAtsExtract
    Result = Data.define(:ok?, :assist, :error)

    def call(raw_url: nil, assist: nil)
      if assist.nil?
        created = CreateAtsAssist.new.call(raw_url: raw_url)
        return Result.new(ok?: false, assist: nil, error: created.error) unless created.ok?
        assist = created.assist
      elsif !%w[pending failed ready].include?(assist.status)
        return Result.new(ok?: false, assist: assist, error: "assist is #{assist.status}")
      end

      assist.update!(status: "hydrating", error_message: nil)
      AtsExtractJob.perform_later(assist.id)
      Result.new(ok?: true, assist: assist, error: nil)
    end
  end
end
