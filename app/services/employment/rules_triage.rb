# frozen_string_literal: true

module Employment
  class RulesTriage
    Result = Data.define(:score, :label, :rationale)

    def initialize(profile: Profile.load)
      @profile = profile
    end

    def call(job)
      title = job.title.to_s
      location = job.location.to_s
      blob = [ title, location, job.description ].compact.join("\n")
      matched = []
      penalized = []
      score = 35

      @profile.must_not.each do |term|
        return Result.new(score: 0, label: "skip", rationale: "must-not: #{term}") if match?(blob, term)
      end

      missing = @profile.must_have.reject { |term| match?(blob, term) }
      if missing.any?
        return Result.new(score: 10, label: "skip", rationale: "missing must-have: #{missing.join(', ')}")
      end

      @profile.boost_title_patterns.each do |pattern|
        if match?(title, pattern)
          score += 12
          matched << pattern.strip
        end
      end

      @profile.penalize_title_patterns.each do |pattern|
        if match?(title, pattern)
          score -= 22
          penalized << pattern.strip
        end
      end

      @profile.location_prefs.each do |pref|
        if match?(location, pref)
          score += 6
          matched << "location:#{pref}"
          break
        end
      end

      if @profile.remote_preference == "prefer" && (job.remote? || location.match?(/remote/i))
        score += 8
        matched << "remote"
      end

      score = score.clamp(0, 100)
      Result.new(score: score, label: label_for(score), rationale: rationale(matched, penalized))
    end

    def apply!(job)
      result = call(job)
      job.update!(score: result.score, label: result.label, rationale: result.rationale)
      result
    end

    def triage_unscored!(scope = Job.unscored)
      scope.find_each.count { |job| apply!(job); true }
    end

    private

    def match?(haystack, pattern) = haystack.to_s.match?(/#{Regexp.escape(pattern)}/i)

    def label_for(score)
      if score >= @profile.strong_threshold then "strong"
      elsif score >= @profile.maybe_threshold then "maybe"
      else "skip"
      end
    end

    def rationale(matched, penalized)
      parts = []
      parts << "matched: #{matched.uniq.join(', ')}" if matched.any?
      parts << "penalized: #{penalized.uniq.join(', ')}" if penalized.any?
      parts.presence&.join("; ") || "matched: none; penalized: none"
    end
  end
end
