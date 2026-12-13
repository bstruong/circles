# frozen_string_literal: true

require "test_helper"

class McpToolErrorsTest < ActionDispatch::IntegrationTest
  TOKEN = "test-mcp-bearer-token-errors"

  setup do
    @previous_token = ENV["MCP_BEARER_TOKEN"]
    ENV["MCP_BEARER_TOKEN"] = TOKEN
  end

  teardown do
    @previous_token ? ENV["MCP_BEARER_TOKEN"] = @previous_token : ENV.delete("MCP_BEARER_TOKEN")
  end

  test "tools/list stays at 40 employment tools without bare aliases" do
    post_mcp(initialize_payload)
    post_mcp({ jsonrpc: "2.0", id: 2, method: "tools/list", params: {} })
    names = JSON.parse(response.body).dig("result", "tools").map { |t| t["name"] }
    employment = names.select { |n| n.start_with?("employment.") }
    assert_equal 40, employment.size
    assert_includes employment, "employment.apply_log_summary"

    refute_includes employment, "apply_log_list"
  end

  test "bare known suffix returns isError did-you-mean" do
    post_mcp(initialize_payload)
    post_mcp(jsonrpc: "2.0", id: 3, method: "tools/call",
             params: { name: "apply_log_list", arguments: {} })
    result = JSON.parse(response.body)["result"]
    assert result["isError"]
    text = result.dig("content", 0, "text").to_s
    assert_match(/did you mean/i, text)
    assert_match(/employment\.apply_log_list/, text)
    assert_raises(JSON::ParserError) { JSON.parse(text) }
  end

  test "unknown name stays tool-not-found JSON-RPC error" do
    post_mcp(initialize_payload)
    post_mcp(jsonrpc: "2.0", id: 4, method: "tools/call",
             params: { name: "totally_unknown_tool", arguments: {} })
    body = JSON.parse(response.body)
    assert body["error"]
    assert_match(/not found/i, "#{body.dig("error", "data")}#{body.dig("error", "message")}")
  end

  test "missing required args names the keys" do
    post_mcp(initialize_payload)
    post_mcp(jsonrpc: "2.0", id: 5, method: "tools/call",
             params: { name: "employment.apply_log_create", arguments: { company_name: "X" } })
    text = JSON.parse(response.body).dig("result", "content", 0, "text").to_s
    assert_match(/role_title/, text)
    assert_match(/ats_provider/, text)
    assert_match(/resume_variant/, text)
  end

  test "apply_log_list unknown args return isError not Internal error" do
    post_mcp(initialize_payload)
    post_mcp(jsonrpc: "2.0", id: 6, method: "tools/call",
             params: { name: "employment.apply_log_list", arguments: { page: 1, offset: 0 } })
    body = JSON.parse(response.body)
    refute body["error"], "expected tools/call result, not JSON-RPC Internal error"
    result = body["result"]
    assert result["isError"]
    text = result.dig("content", 0, "text").to_s
    # Schema additionalProperties:false may reject first; tool allow-list is the fallback.
    assert_match(/Unknown argument|disallowed additional property/i, text)
    assert_match(/\bpage\b/, text)
    assert_match(/\boffset\b/, text)
    refute_match(/Internal error/i, text)
  end

  private

  def post_mcp(payload)
    post "/mcp", params: payload.to_json,
      headers: {
        "CONTENT_TYPE" => "application/json", "ACCEPT" => "application/json",
        "Authorization" => "Bearer #{TOKEN}"
      }
  end

  def initialize_payload
    {
      jsonrpc: "2.0", id: 1, method: "initialize",
      params: {
        protocolVersion: "2025-11-25", capabilities: {},
        clientInfo: { name: "circles-errors-test", version: "0.0.1" }
      }
    }
  end
end
