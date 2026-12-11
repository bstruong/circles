# frozen_string_literal: true

module Employment
  class Profile
    PATH = Rails.root.join("config/employment_profile.yml")

    def self.load
      new(YAML.safe_load_file(PATH, permitted_classes: [ Symbol ], aliases: true) || {})
    end

    def initialize(data)
      @data = data
    end

    def strong_threshold = @data.dig("thresholds", "strong") || 75
    def maybe_threshold = @data.dig("thresholds", "maybe") || 60
    def boost_title_patterns = Array(@data.dig("title", "boost"))
    def penalize_title_patterns = Array(@data.dig("title", "penalize"))
    def must_have = Array(@data["must_have"])
    def must_not = Array(@data["must_not"])
    def location_prefs = Array(@data.dig("location", "prefer"))
    def remote_preference = @data.dig("location", "remote").to_s
    def linkedin_url = @data.dig("links", "linkedin").to_s.presence
    def github_url = @data.dig("links", "github").to_s.presence

    def follow_up_business_days
      raw = @data.dig("outreach", "follow_up_business_days")
      n = Integer(raw, exception: false)
      return 5 if n.nil? || n <= 0

      n
    end

    def apply_follow_up_days
      raw = @data.dig("apply_log", "follow_up_days")
      n = Integer(raw, exception: false)
      return 7 if n.nil? || n <= 0

      n
    end
  end
end
