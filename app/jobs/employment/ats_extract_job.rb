# frozen_string_literal: true

require "net/http"
require "json"

class Employment::AtsExtractJob < ApplicationJob
  queue_as :default

  def perform(assist_id)
    assist = Employment::AtsAssist.find(assist_id)
    base = ENV.fetch("ATS_EXTRACT_URL", "http://extract:8787")
    uri = URI.join(base.end_with?("/") ? base : "#{base}/", "extract")
    res = Net::HTTP.start(uri.host, uri.port, open_timeout: 5, read_timeout: 120) do |http|
      req = Net::HTTP::Post.new(uri)
      req["Content-Type"] = "application/json"
      req.body = { url: assist.source_url }.to_json
      http.request(req)
    end
    unless res.is_a?(Net::HTTPSuccess)
      Employment::AtsHydrate.new.mark_failed!(assist, res.body.to_s.presence || "extract HTTP #{res.code}")
      return
    end
    Employment::AtsHydrate.new.apply_json!(assist, res.body)
  rescue StandardError => e
    Employment::AtsHydrate.new.mark_failed!(assist, e.message) if assist
  end
end
