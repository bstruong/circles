# frozen_string_literal: true

require "test_helper"

class Circles::Mcp::BearerTokenVerifierTest < ActiveSupport::TestCase
  setup do
    @previous = ENV["MCP_BEARER_TOKEN"]
    ENV["MCP_BEARER_TOKEN"] = "expected-secret"
    @verifier = Circles::Mcp::BearerTokenVerifier.new
  end

  teardown do
    if @previous
      ENV["MCP_BEARER_TOKEN"] = @previous
    else
      ENV.delete("MCP_BEARER_TOKEN")
    end
  end

  test "accepts matching token" do
    token = @verifier.verify("expected-secret")
    assert_equal "circles-mcp", token.subject
  end

  test "rejects wrong token" do
    assert_raises(MCP::Server::OAuth::InvalidTokenError) do
      @verifier.verify("other")
    end
  end

  test "rejects when env token blank" do
    ENV["MCP_BEARER_TOKEN"] = ""
    assert_raises(MCP::Server::OAuth::InvalidTokenError) do
      @verifier.verify("expected-secret")
    end
  end
end
