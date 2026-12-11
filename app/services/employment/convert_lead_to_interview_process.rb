# frozen_string_literal: true

module Employment
  # Lead → interview process (D9). Rejects if already converted or process exists.
  class ConvertLeadToInterviewProcess
    Result = Data.define(:ok?, :process, :error)

    def call(lead)
      return fail_result("lead already converted") if lead.stage == "converted"
      if InterviewProcess.exists?(source_lead_id: lead.id)
        return fail_result("interview process already exists for lead")
      end
      template = StageTemplate.defaults.includes(:steps).first
      return fail_result("default stage template missing") unless template

      process = nil
      OutreachOpportunity.transaction do
        now = Time.current
        process = InterviewProcess.create!(
          company_name: lead.company_name, role_title: lead.role_title,
          status: "active", source_lead: lead, stage_template: template,
          converted_at: now
        )
        template.steps.each do |step|
          process.stages.create!(
            position: step.position, stage_kind: step.stage_kind,
            label: step.default_label, status: "planned"
          )
        end
        lead.update!(stage: "converted", closed_at: lead.closed_at || now)
        lead.reminders.pending_or_snoozed.find_each { |r| r.update!(status: "canceled") }
        SyncOpportunityNextReminder.new.call(lead)
      end
      Result.new(ok?: true, process: process, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      fail_result(e.record.errors.full_messages.to_sentence)
    end

    private

    def fail_result(message) = Result.new(ok?: false, process: nil, error: message)
  end
end
