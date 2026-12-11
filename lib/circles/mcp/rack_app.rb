# frozen_string_literal: true

require "json"

module Circles
  module Mcp
    # Thin Rack wrapper: Bearer-protected GET /mcp/health, then Streamable HTTP transport.
    class RackApp
      HEALTH_BODY = { ok: true }.freeze

      def initialize(transport, verifier: BearerTokenVerifier.new)
        @transport = transport
        @verifier = verifier
      end

      def call(env)
        request = Rack::Request.new(env)
        return health_response(request) if health_request?(request)

        @transport.call(env)
      end

      private

      def health_request?(request)
        request.get? && request.path_info == "/health"
      end

      def health_response(request)
        token = bearer_token_from(request)
        unless token
          return unauthorized_response
        end

        begin
          @verifier.verify(token)
        rescue MCP::Server::OAuth::Error
          return unauthorized_response
        end

        [
          200,
          {
            "content-type" => "application/json",
            "cache-control" => "no-store"
          },
          [ HEALTH_BODY.to_json ]
        ]
      end

      def bearer_token_from(request)
        header = request.get_header("HTTP_AUTHORIZATION").to_s
        match = header.match(/\ABearer\s+(\S+)\z/i)
        match && match[1]
      end

      def unauthorized_response
        [
          401,
          {
            "content-type" => "application/json",
            "www-authenticate" => "Bearer",
            "cache-control" => "no-store"
          },
          [ { error: "unauthorized" }.to_json ]
        ]
      end
    end
  end
end
