# frozen_string_literal: true

module Employment
  # One-way application → interview process (D10/D12/D15).
  class ConvertApplicationToInterviewProcess
    Result = Data.define(:ok?, :process, :error)

    def call(application)
      if InterviewProcess.exists?(source_application_id: application.id)
        return fail!("interview process already exists for this application")
      end

      template = StageTemplate.defaults.first
      return fail!("default stage template is missing") if template.nil?
      return fail!("default stage template has no steps") if template.steps.empty?

      process = nil
      Application.transaction do
        process = InterviewProcess.create!(
          company_name: application.company_name,
          role_title: application.role_title,
          status: "active",
          source_application: application,
          stage_template: template,
          board_job_id: application.job_id,
          converted_at: Time.current
        )
        template.steps.each do |step|
          process.stages.create!(
            position: step.position,
            stage_kind: step.stage_kind,
            label: step.default_label,
            status: "planned"
          )
        end
        application.update!(
          status: "interview",
          next_action: nil,
          next_action_at: nil,
          last_touched_at: Time.current
        )
      end

      Result.new(ok?: true, process: process, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, process: nil, error: e.record.errors.full_messages.to_sentence)
    end

    private

    def fail!(msg) = Result.new(ok?: false, process: nil, error: msg)
  end
end
