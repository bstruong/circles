# frozen_string_literal: true

require "mcp"

module Circles
  module Mcp
    SERVER_NAME = "circles"
    SERVER_VERSION = "0.1.0"

    module_function

    # MCP Streamable HTTP DNS-rebinding Host allow-list (mcp gem transport).
    # Loopback is also baked into the gem; listed here so defaults are explicit and
    # env docs / k8s stay aligned. Do not disable the check or allow "*".
    DEFAULT_ALLOWED_HOSTS = [
      "localhost",
      "127.0.0.1",
      "circles-mcp",
      "circles-mcp.example.ts.net",
      "www.example.com", # Rails integration-test default host
      "example.com"
    ].freeze

    def bearer_token
      ENV.fetch("MCP_BEARER_TOKEN", "")
    end

    def allowed_hosts
      hosts = DEFAULT_ALLOWED_HOSTS.dup
      hosts.concat(ENV.fetch("MCP_ALLOWED_HOSTS", "").split(",").map(&:strip).reject(&:empty?))
      hosts.uniq
    end

    def tools
      EmploymentReadTools::ALL + EmploymentWriteTools::ALL
    end

    def build_server
      MCP::Server.new(
        name: SERVER_NAME,
        title: "Circles MCP",
        version: SERVER_VERSION,
        instructions: "Employment CRM tools for Circles. Read-only by default; write tools are narrow and never delete.",
        tools: tools,
      ).tap do |server|
        server.tools_list_handler do |request|
          name = request[:name]
          next tools if name.nil? || tools.any? { |t| t.name_value == name }

          suggestion = Support.suggest_employment_tool(name)
          next [] unless suggestion

          [ MCP::Tool.define(name: name, description: "Unknown-tool hint") { |*|
              Support.json_error("Unknown tool '#{name}'. Did you mean #{suggestion}?")
            }
          ]
        end
      end
    end

    def build_transport(server = build_server)
      MCP::Server::Transports::StreamableHTTPTransport.new(
        server,
        token_verifier: BearerTokenVerifier.new,
        allowed_hosts: allowed_hosts,
        # Stateless keeps Tailscale/k8s single-replica simple and survives route reload in development.
        stateless: true,
        enable_json_response: true,
      )
    end

    def rack_app
      RackApp.new(build_transport)
    end
  end
end
