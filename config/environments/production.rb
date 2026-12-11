require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Workstation Compose serves HTTP on 127.0.0.1:3000. Lab/k8s sets
  # CIRCLES_FORCE_SSL=true behind Tailscale Serve. Never expose production HTTP
  # on a public interface without forcing SSL (or terminating TLS at the edge).
  if ENV["CIRCLES_FORCE_SSL"] == "true"
    config.assume_ssl = true
    config.force_ssl = true
  else
    config.assume_ssl = false
    config.force_ssl = false
  end

  # Skip redirect for in-cluster probes and MCP (Tailscale Serve owns browser HTTPS).
  config.ssl_options = {
    redirect: {
      exclude: ->(request) { request.path == "/up" || request.path.start_with?("/mcp") }
    }
  }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  # config.cache_store = :mem_cache_store

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  # APP_HOST may be a bare hostname or a full https:// URL (k8s / ntfy).
  mailer_scheme = ENV["CIRCLES_FORCE_SSL"] == "true" ? "https" : "http"
  mailer_base = ENV.fetch("APP_HOST", "localhost")
  mailer_base = "#{mailer_scheme}://#{mailer_base}" unless mailer_base.match?(%r{\Ahttps?://}i)
  mailer_uri = URI.parse(mailer_base)
  mailer_opts = {
    host: mailer_uri.host || "localhost",
    protocol: mailer_uri.scheme || mailer_scheme
  }
  mailer_port = ENV["APP_PORT"].presence || mailer_uri.port
  if mailer_port && !((mailer_opts[:protocol] == "https" && mailer_port.to_i == 443) ||
                      (mailer_opts[:protocol] == "http" && mailer_port.to_i == 80))
    mailer_opts[:port] = mailer_port
  end
  config.action_mailer.default_url_options = mailer_opts

  # HostAuthorization off for Compose/k8s probes. Safe only on private networks
  # (Tailscale / loopback). Re-enable config.hosts before any public Ingress.
  # MCP Streamable HTTP Host validation is separate (Circles::Mcp.allowed_hosts).
  config.hosts.clear

  # Turbo Streams (async Cable in same Puma as Solid Queue) for Employment assist live refresh.
  config.action_cable.allowed_request_origins = [
    %r{\Ahttps?://127\.0\.0\.1(:\d+)?\z},
    %r{\Ahttps?://localhost(:\d+)?\z},
    %r{\Ahttps?://circles-mcp(\.example\.ts\.net)?(:\d+)?\z}
  ]

  # Specify outgoing SMTP server. Remember to add smtp/* credentials via bin/rails credentials:edit.
  # config.action_mailer.smtp_settings = {
  #   user_name: Rails.application.credentials.dig(:smtp, :user_name),
  #   password: Rails.application.credentials.dig(:smtp, :password),
  #   address: "smtp.example.com",
  #   port: 587,
  #   authentication: :plain
  # }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
