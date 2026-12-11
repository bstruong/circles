# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError

  # De-duplicated ntfy on failure. around_perform covers bare raises (Solid Queue
  # failed executions); after_discard covers discard_on / exhausted retry_on.
  # Declaring retry_on on a job is opt-in — we do not globally retry StandardError.
  around_perform do |job, block|
    block.call
  rescue StandardError => error
    Circles::Notifications::NtfyService.notify_failed_job!(job, error)
    raise
  end

  after_discard do |job, error|
    Circles::Notifications::NtfyService.notify_failed_job!(job, error)
  end
end
