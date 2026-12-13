# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::SupportTest < ActiveSupport::TestCase
  test "suggest_employment_tool prefixes bare known names" do
    assert_equal "employment.apply_log_list",
      Circles::Mcp::Support.suggest_employment_tool("apply_log_list")
    assert_equal "employment.apply_log_create",
      Circles::Mcp::Support.suggest_employment_tool("apply_log_create")
  end

  test "suggest_employment_tool returns nil for canonical or unknown" do
    assert_nil Circles::Mcp::Support.suggest_employment_tool("employment.apply_log_list")
    assert_nil Circles::Mcp::Support.suggest_employment_tool("not_a_real_tool")
    assert_nil Circles::Mcp::Support.suggest_employment_tool("")
    assert_nil Circles::Mcp::Support.suggest_employment_tool(nil)
  end

  test "reject_unknown_args returns nil when keys are allowed" do
    assert_nil Circles::Mcp::Support.reject_unknown_args({ status: "applied", q: "x" }, %i[status limit q])
    assert_nil Circles::Mcp::Support.reject_unknown_args({}, %i[status limit q])
  end

  test "reject_unknown_args lists unknown keys and supported set" do
    err = Circles::Mcp::Support.reject_unknown_args({ page: 1, offset: 0, q: "x" }, %i[status limit q])
    assert err.error?
    text = err.content.first[:text] || err.content.first["text"]
    assert_match(/Unknown argument\(s\): offset, page/, text)
    assert_match(/Supported: limit, q, status/, text)
  end
end
