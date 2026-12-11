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
end
