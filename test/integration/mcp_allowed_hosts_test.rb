# frozen_string_literal: true

require "test_helper"

class McpAllowedHostsTest < ActionDispatch::IntegrationTest
  TOKEN = "test-mcp-bearer-token-hosts"
  MAGIC_DNS_HOST = "circles-mcp.example.ts.net"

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

  test "tools/list with MagicDNS Host and valid Bearer returns 39 employment tools" do
    post_mcp(initialize_payload, host: MAGIC_DNS_HOST)
    assert_response :success

    post_mcp({ jsonrpc: "2.0", id: 2, method: "tools/list", params: {} }, host: MAGIC_DNS_HOST)
    assert_response :success

    body = JSON.parse(response.body)
    tools = body.dig("result", "tools")
    assert_kind_of Array, tools
    names = tools.map { |t| t["name"] }
    employment = names.select { |n| n.start_with?("employment.") }
    assert_equal 39, employment.size, "expected 39 employment.* tools, got #{employment.size}: #{employment}"
    assert_includes employment, "employment.outreach_reminder_create"
    assert_includes employment, "employment.apply_log_create_batch"
    assert_includes employment, "employment.apply_log_update_status_batch"
    assert_includes employment, "employment.interview_stage_update"
    assert_includes employment, "employment.commitment_create"
    assert_includes employment, "employment.commitments_overdue"
    assert_includes employment, "employment.outreach_reminder_snooze"
    assert_equal employment, names, "tools/list should only advertise employment.* tools"
  end

  test "POST with unlisted Host returns JSON-RPC -32600 Invalid Host header" do
    post_mcp(initialize_payload, host: "evil.example.com")
    assert_response :forbidden

    body = JSON.parse(response.body)
    assert_equal "2.0", body["jsonrpc"]
    assert_equal(-32600, body.dig("error", "code"))
    assert_match(/Invalid Host header/i, body.dig("error", "message").to_s)
    refute_includes response.body, TOKEN
  end

  test "POST with allowed Host but missing Bearer returns 401" do
    post "/mcp",
      params: initialize_payload.to_json,
      headers: json_headers.merge("Host" => MAGIC_DNS_HOST)
    assert_response :unauthorized
    refute_includes response.body, TOKEN
  end

  test "default allowed_hosts include MagicDNS and loopback; MCP_ALLOWED_HOSTS appends" do
    assert_includes Circles::Mcp.allowed_hosts, MAGIC_DNS_HOST
    assert_includes Circles::Mcp.allowed_hosts, "circles-mcp"
    assert_includes Circles::Mcp.allowed_hosts, "localhost"
    assert_includes Circles::Mcp.allowed_hosts, "127.0.0.1"

    previous = ENV["MCP_ALLOWED_HOSTS"]
    ENV["MCP_ALLOWED_HOSTS"] = "extra-mcp.example, another.example"
    hosts = Circles::Mcp.allowed_hosts
    assert_includes hosts, "extra-mcp.example"
    assert_includes hosts, "another.example"
    assert_includes hosts, MAGIC_DNS_HOST
  ensure
    if previous
      ENV["MCP_ALLOWED_HOSTS"] = previous
    else
      ENV.delete("MCP_ALLOWED_HOSTS")
    end
  end

  private

  def post_mcp(payload, host:)
    post "/mcp",
      params: payload.to_json,
      headers: json_headers.merge(
        "Host" => host,
        "Authorization" => "Bearer #{TOKEN}"
      )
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
        clientInfo: { name: "circles-hosts-test", version: "0.0.1" }
      }
    }
  end
end
