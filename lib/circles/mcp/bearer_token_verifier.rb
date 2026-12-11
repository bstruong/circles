# frozen_string_literal: true

require "digest"
require "mcp"

module Circles
  module Mcp
    # Static shared-secret verifier for MCP_BEARER_TOKEN.
    # Digests both sides before secure_compare so length cannot leak.
    class BearerTokenVerifier
      def verify(token)
        expected = Circles::Mcp.bearer_token
        raise MCP::Server::OAuth::InvalidTokenError, "invalid_token" if expected.empty?

        presented = token.to_s
        raise MCP::Server::OAuth::InvalidTokenError, "invalid_token" if presented.empty?

        presented_digest = Digest::SHA256.digest(presented)
        expected_digest = Digest::SHA256.digest(expected)

        unless ActiveSupport::SecurityUtils.secure_compare(presented_digest, expected_digest)
          raise MCP::Server::OAuth::InvalidTokenError, "invalid_token"
        end

        MCP::Server::OAuth::AccessToken.new(
          token: presented,
          subject: "circles-mcp",
          client_id: "circles-mcp",
          scopes: [],
        )
      end
    end
  end
end
