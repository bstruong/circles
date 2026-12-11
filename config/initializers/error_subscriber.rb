# frozen_string_literal: true

# Push rate-limited ntfy alerts for unhandled exceptions (no GlitchTip/Sentry).
class CirclesErrorSubscriber
  def report(error, handled:, severity:, context:, source: nil)
    return if handled
    return if severity.to_s == "info"

    Circles::Notifications::NtfyService.notify_exception!(error, context: context)
  rescue StandardError => e
    Rails.logger.error("[CirclesErrorSubscriber] #{e.class}: #{e.message}")
  end
end

Rails.error.subscribe(CirclesErrorSubscriber.new)
