# frozen_string_literal: true

module Employment
  class PipelineUpdate
    def call(job, status:)
      raise ArgumentError, "invalid status" unless Job::STATUSES.include?(status)

      job.update!(status: status)
      job
    end
  end
end
