# frozen_string_literal: true

require "test_helper"

class McpEmploymentReadsTest < ActionDispatch::IntegrationTest
  TOKEN = "test-mcp-bearer-token-m2"

  setup do
    @previous_token = ENV["MCP_BEARER_TOKEN"]
    ENV["MCP_BEARER_TOKEN"] = TOKEN
    @resume = Employment::Document.create!(
      kind: "resume", label: "MCP Int Resume",
      fingerprint: SecureRandom.hex(32), source: "upload"
    )
    Employment::Application.create!(
      company_name: "Integra", role_title: "FDE",
      status: "saved", ats_provider: "other", resume_document: @resume,
      jd_url: "https://example.com/jobs/integra-mcp-read"
    )
  end

  teardown do
    if @previous_token
      ENV["MCP_BEARER_TOKEN"] = @previous_token
    else
      ENV.delete("MCP_BEARER_TOKEN")
    end
  end

  test "tools/list advertises employment read tools" do
    post_mcp(initialize_payload)
    assert_response :success

    post_mcp({ jsonrpc: "2.0", id: 2, method: "tools/list", params: {} })
    assert_response :success
    names = JSON.parse(response.body).dig("result", "tools").map { |t| t["name"] }
    assert_includes names, "employment.apply_log_list"
    assert_includes names, "employment.lead_get"
    assert_includes names, "employment.board_jobs_get"
    assert_includes names, "employment.pipeline_get"
  end

  test "tools/call apply_log_list returns rows" do
    post_mcp(initialize_payload)
    post_mcp(
      {
        jsonrpc: "2.0",
        id: 3,
        method: "tools/call",
        params: { name: "employment.apply_log_list", arguments: { q: "Integra", limit: 10 } }
      }
    )
    assert_response :success
    result = JSON.parse(response.body)["result"]
    refute result["isError"]
    payload = JSON.parse(result["content"].first["text"])
    assert_equal "Integra", payload["applications"].first["company_name"]
  end

  private

  def post_mcp(payload)
    post "/mcp",
      params: payload.to_json,
      headers: {
        "CONTENT_TYPE" => "application/json",
        "ACCEPT" => "application/json",
        "Authorization" => "Bearer #{TOKEN}"
      }
  end

  def initialize_payload
    {
      jsonrpc: "2.0",
      id: 1,
      method: "initialize",
      params: {
        protocolVersion: "2025-11-25",
        capabilities: {},
        clientInfo: { name: "circles-m2-test", version: "0.0.1" }
      }
    }
  end
end
