# frozen_string_literal: true

module Employment
  NormalizedAssistExtract = Data.define(
    :ats_provider, :canonical_url, :company_name, :role_title, :jd_text, :questions
  )


  class AtsPromptPackage
    # Role families for triage/cover/Q&A framing (Gemini paste package).
    LENSES = {
      "fde" => {
        label: "Forward Deployed / Solutions Engineer",
        triage: "customer-facing technical delivery, onsite/partner work, systems + product judgment",
        cover: "FDE voice: ownership at the edge, debugging with customers, shipping under ambiguity"
      },
      "swe" => {
        label: "Software Engineer (mid-level / L4)",
        triage: "product-quality code, systems design, ownership of services/features at mid/L4 scope",
        cover: "SWE voice: concrete systems impact, code quality, collaboration; mid-level/L4 calibration"
      },
      "product" => {
        label: "Product Engineer",
        triage: "end-to-end product craft, UX judgment, shipping user-facing outcomes with engineers/PMs",
        cover: "Product Engineer voice: user impact, rapid iteration, bridging product and engineering"
      },
      "applied_ai" => {
        label: "Applied AI Engineer",
        triage: "LLM/agent systems in production, evals, tooling, reliable AI features (not research-only)",
        cover: "Applied AI voice: production LLM apps, evals/guardrails, pragmatic model use"
      }
    }.freeze

    def initialize(extract, profile: Profile.load)
      @extract, @profile = extract, profile
    end

    def call
      qs = Array(@extract.questions)
      q_block = if qs.empty?
        "_No draft-worthy questions after filter. Do not submit; draft 3 likely Why-us / role Q&As._"
      else
        qs.map.with_index(1) { |q, i|
          label = q.is_a?(Hash) ? (q["label"] || q[:label]) : q.to_s
          req = q.is_a?(Hash) && (q["required"] || q[:required]) ? " (required)" : ""
          "#{i}. #{label}#{req}"
        }.join("\n")
      end
      omitted = @extract.respond_to?(:omitted_questions) ? Array(@extract.omitted_questions) : []
      omit_note = if omitted.any?
        "\n\n_Omitted contact/upload/EEO fields: #{omitted.first(8).join(", ")}#{', …' if omitted.size > 8}_"
      else
        ""
      end

      lens_key = self.class.lens_for(@extract.role_title)
      lens = LENSES.fetch(lens_key)
      families = LENSES.values.map { |l| l[:label] }.join("; ")
      company = @extract.company_name.presence || "unknown"
      role = @extract.role_title.presence || "unknown"
      boosts = @profile.boost_title_patterns.join(", ").presence || "none"
      locs = @profile.location_prefs.join(", ").presence || "none"
      remote = @profile.remote_preference.presence || "n/a"
      jd = @extract.jd_text.to_s.strip.presence || "empty"

      <<~MD
        You are helping with a job application draft. Do NOT submit anything.

        ## Preferences
        - Title boosts: #{boosts}
        - Locations: #{locs} (remote: #{remote})
        - Role family for this JD: **#{lens[:label]}** (key=#{lens_key})

        ## Resume / bullets
        [paste resume / bullets matched to #{lens[:label]}]

        ## Role
        - #{company} / #{role} / #{@extract.ats_provider}
        - #{@extract.canonical_url}

        ## JD
        #{jd}

        ## Questions (draft answers only)
        #{q_block}#{omit_note}

        ## Tasks
        1) Triage: 0-100, strong|maybe|skip. Fit for **#{lens[:label]}** (#{lens[:triage]}). Locations: SF Bay / Remote. If title is ambiguous, say which of these families fits best: #{families}.
        2) Cover letter: concise, JD-specific, no fabrication. #{lens[:cover]}.
        3) Answers: one per listed question (or 3 likely Why-us / role prompts if none), calibrated to #{lens[:label]}.
        Be concrete; flag unknowns instead of inventing.
      MD
    end

    def self.lens_for(role_title)
      explicit_lens(role_title) || "swe"
    end

    # Nil when title does not match a known family (resume suggest stays blank).
    def self.explicit_lens(role_title)
      t = role_title.to_s.downcase
      return "fde" if t.match?(/forward deployed|\bfde\b|field engineer|solutions engineer/)
      return "applied_ai" if t.match?(/applied ai|\bai engineer\b|machine learning engineer|\bml engineer\b|llm|generative ai/)
      return "product" if t.match?(/product engineer|product-focused engineer/)
      return "swe" if t.match?(/software engineer|\bswe\b|full[- ]?stack|backend engineer|frontend engineer|founding software|\bl4\b|mid[- ]?level/)

      nil
    end
  end
end
