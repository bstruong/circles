# frozen_string_literal: true

require "test_helper"

class McpAuthTest < ActionDispatch::IntegrationTest
  TOKEN = "test-mcp-bearer-token-m1"

  setup do
    @previous_token = ENV["MCP_BEARER_TOKEN"]
    ENV["MCP_BEARER_TOKEN"] = TOKEN
  end

  teardown do
    if @previous_token
      ENV["MCP_BEARER_TOKEN"] = @previous_token
    else
      ENV.delete("MCP_BEARER_TOKEN")
    end
  end

  test "health without Authorization returns 401" do
    get "/mcp/health"
    assert_response :unauthorized
    assert_equal "Bearer", response.headers["WWW-Authenticate"]
    refute_includes response.body, TOKEN
  end

  test "health with bad Bearer returns 401" do
    get "/mcp/health", headers: bearer("wrong-token")
    assert_response :unauthorized
    refute_includes response.body, TOKEN
    refute_includes response.body, "wrong-token"
  end

  test "health with good Bearer returns ok" do
    get "/mcp/health", headers: bearer(TOKEN)
    assert_response :success
    assert_equal({ "ok" => true }, JSON.parse(response.body))
    refute_includes response.body, TOKEN
  end

  test "mcp initialize without Authorization returns 401" do
    post "/mcp",
      params: initialize_payload.to_json,
      headers: json_headers
    assert_response :unauthorized
  end

  test "mcp initialize with bad Bearer returns 401" do
    post "/mcp",
      params: initialize_payload.to_json,
      headers: json_headers.merge(bearer("nope"))
    assert_response :unauthorized
  end

  test "mcp initialize with good Bearer returns server capabilities" do
    post "/mcp",
      params: initialize_payload.to_json,
      headers: json_headers.merge(bearer(TOKEN))
    assert_response :success

    body = JSON.parse(response.body)
    assert_equal "2.0", body["jsonrpc"]
    assert body.dig("result", "serverInfo", "name").present?
    assert_equal "circles", body.dig("result", "serverInfo", "name")
  end

  test "mcp tools/list with good Bearer returns tool catalog" do
    post "/mcp",
      params: initialize_payload.to_json,
      headers: json_headers.merge(bearer(TOKEN))
    assert_response :success

    post "/mcp",
      params: {
        jsonrpc: "2.0",
        id: 2,
        method: "tools/list",
        params: {}
      }.to_json,
      headers: json_headers.merge(bearer(TOKEN))
    assert_response :success

    body = JSON.parse(response.body)
    assert body.key?("result")
    assert_kind_of Array, body.dig("result", "tools")
  end

  private

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end

  def json_headers
    {
      "CONTENT_TYPE" => "application/json",
      "ACCEPT" => "application/json"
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
        clientInfo: { name: "circles-test", version: "0.0.1" }
      }
    }
  end
end
