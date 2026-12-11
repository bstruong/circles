# frozen_string_literal: true

module Friday
  module Tools
    class ConferenceLogTouch
      def name = "conference.log_touch"
      def write? = true
      def summary(connection_id:, touch_type:, notes: nil) = "Log #{touch_type} on Conference::Connection ##{connection_id}"
      def call(connection_id:, touch_type:, notes: nil)
        Conference::LogTouch.new.call(Conference::Connection.find(connection_id), touch_type: touch_type, notes: notes)
      end
    end

    class EmploymentPipelineUpdate
      def name = "employment.pipeline_update"
      def write? = true
      def summary(job_id:, status:) = "Set Employment::Job ##{job_id} to #{status}"
      def call(job_id:, status:)
        Employment::PipelineUpdate.new.call(Employment::Job.find(job_id), status: status)
      end
    end

    class ClientsStageChange
      def name = "clients.stage_change"
      def write? = true
      def summary(lead_id:, stage:) = "Move Clients::Lead ##{lead_id} to #{stage}"
      def call(lead_id:, stage:)
        Clients::StageChange.new.call(Clients::Lead.find(lead_id), stage: stage)
      end
    end

    class ClientsApproveDraft
      def name = "clients.approve_draft"
      def write? = true
      def summary(draft_id:, status:) = "Mark Clients::OutreachDraft ##{draft_id} #{status} (never sends)"
      def call(draft_id:, status:)
        Clients::ApproveDraft.new.call(Clients::OutreachDraft.find(draft_id), status: status)
      end
    end
  end
end
