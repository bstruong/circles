# frozen_string_literal: true

require "test_helper"

class McpEmploymentWritesTest < ActionDispatch::IntegrationTest
  TOKEN = "test-mcp-bearer-token-m3"

  setup do
    @previous_token = ENV["MCP_BEARER_TOKEN"]
    ENV["MCP_BEARER_TOKEN"] = TOKEN
    Employment::SeedCatalogDocuments.new.call
  end

  teardown do
    if @previous_token
      ENV["MCP_BEARER_TOKEN"] = @previous_token
    else
      ENV.delete("MCP_BEARER_TOKEN")
    end
  end

  test "tools/call apply_log_create_batch happy path creates two" do
    post_mcp(initialize_payload)
    count_before = Employment::Application.count
    result = call_batch([
      { company_name: "BatchHappyA", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
        jd_url: "https://example.com/batch-happy-a" },
      { company_name: "BatchHappyB", role_title: "FDE", ats_provider: "ashby", resume_variant: "fde",
        jd_url: "https://example.com/batch-happy-b" }
    ])
    assert_response :success
    refute result["isError"]
    assert_equal 2, result["summary"]["created_count"]
    assert_equal 0, result["summary"]["error_count"]
    assert_equal 2, result["summary"]["total"]
    assert_empty result["errors"]
    assert_equal count_before + 2, Employment::Application.count
    assert Employment::Application.exists?(company_name: "BatchHappyA")
    assert Employment::Application.exists?(company_name: "BatchHappyB")
  end

  test "tools/call apply_log_create_batch partial failure one blank company" do
    post_mcp(initialize_payload)
    result = call_batch([
      { company_name: "", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
        jd_url: "https://example.com/batch-partial-bad" },
      { company_name: "BatchPartialOk", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
        jd_url: "https://example.com/batch-partial-ok" }
    ])
    assert_response :success
    refute result["isError"]
    assert_equal 1, result["summary"]["created_count"]
    assert_equal 1, result["summary"]["error_count"]
    refute_empty result["errors"]
    err = result["errors"].first
    assert_equal 0, err["index"]
    assert err["error"].present?
    assert Employment::Application.exists?(company_name: "BatchPartialOk")
  end

  test "tools/call apply_log_create_batch empty applications array is isError" do
    post_mcp(initialize_payload)
    count_before = Employment::Application.count
    result = call_batch([])
    assert_response :success
    assert result["isError"]
    assert_equal count_before, Employment::Application.count
  end

  test "tools/call apply_log_create_batch duplicate jd_url in batch is isError" do
    post_mcp(initialize_payload)
    count_before = Employment::Application.count
    result = call_batch([
      { company_name: "DupFirst", role_title: "SSE", ats_provider: "other", resume_variant: "swe",
        jd_url: "https://example.com/jobs/dup-batch" },
      { company_name: "DupSecond", role_title: "FDE", ats_provider: "other", resume_variant: "fde",
        jd_url: "https://example.com/jobs/dup-batch" }
    ])
    assert_response :success
    assert result["isError"]
    assert_equal count_before, Employment::Application.count
  end

  test "tools/call apply_log_create persists via service" do
    post_mcp(initialize_payload)
    post_mcp(
      {
        jsonrpc: "2.0",
        id: 2,
        method: "tools/call",
        params: {
          name: "employment.apply_log_create",
          arguments: {
            company_name: "M3Integra",
            role_title: "SSE",
            ats_provider: "other",
            resume_variant: "swe",
            status: "saved",
            jd_url: "https://example.com/jobs/m3-integra"
          }
        }
      }
    )
    assert_response :success
    result = JSON.parse(response.body)["result"]
    refute result["isError"]
    payload = JSON.parse(result["content"].first["text"])
    assert_equal "M3Integra", payload["company_name"]
    assert Employment::Application.exists?(company_name: "M3Integra")
  end

  private

  # Returns tools/call result. On success, merges parsed JSON text + isError:false.
  # On isError, returns the raw MCP result (do not JSON-parse error text).
  def call_batch(applications)
    post_mcp(
      {
        jsonrpc: "2.0",
        id: 2,
        method: "tools/call",
        params: {
          name: "employment.apply_log_create_batch",
          arguments: { applications: applications }
        }
      }
    )
    result = JSON.parse(response.body)["result"]
    return result if result["isError"]

    payload = JSON.parse(result["content"].first["text"])
    payload.merge("isError" => false)
  end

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
        clientInfo: { name: "circles-m3-test", version: "0.0.1" }
      }
    }
  end
end
