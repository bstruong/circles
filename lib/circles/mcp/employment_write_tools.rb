# frozen_string_literal: true

module Circles
  module Mcp
    # v1 Employment MCP write tools — narrow mutations via Employment::* services; never delete.
    module EmploymentWriteTools
      WRITE_ANNOTATIONS = {
        read_only_hint: false,
        destructive_hint: false,
        idempotent_hint: false,
        open_world_hint: false
      }.freeze

      ApplyLogCreate = MCP::Tool.define(
        name: "employment.apply_log_create",
        description: "Log an application (CreateApplication). Requires catalog resume_variant key.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            company_name: { type: "string" },
            role_title: { type: "string" },
            ats_provider: Circles::Mcp::Support.string_enum(Employment::Application::PROVIDERS),
            resume_variant: { type: "string", description: "Catalog key e.g. swe / fde" },
            status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES),
            jd_url: { type: "string" },
            source: { type: "string" },
            location: { type: "string" },
            salary_note: { type: "string" },
            notes: { type: "string" },
            cover_variant: { type: "string" },
            outreach_opportunity_id: { type: "string", description: "Optional link to OutreachOpportunity (canonical for outreach)" }
          },
          required: [ "company_name", "role_title", "ats_provider", "resume_variant", "jd_url" ]
        }
      ) do |server_context:, **args|
        result = Employment::CreateApplication.new.call(args)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.application_json(result.application, detail: true))
      end

      ApplyLogUpdateStatus = MCP::Tool.define(
        name: "employment.apply_log_update_status",
        description: "Update Apply log status / next_action fields only (UpdateApplication sliced).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string" },
            status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES),
            next_action: { type: "string" },
            next_action_at: { type: "string" },
            notes: { type: "string" },
            outreach_opportunity_id: { type: "string", description: "Optional link to OutreachOpportunity" }
          },
          required: [ "id" ]
        }
      ) do |id:, status: nil, next_action: nil, next_action_at: nil, notes: nil, outreach_opportunity_id: nil, server_context:|
        app, err = Circles::Mcp::Support.find_or_error(Employment::Application, id)
        next err if err

        attrs = {
          status: status, next_action: next_action, next_action_at: next_action_at,
          notes: notes, outreach_opportunity_id: outreach_opportunity_id
        }.compact
        result = Employment::UpdateApplication.new.call(app, attrs)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.application_json(result.application, detail: true))
      end

      OutreachContactCreate = MCP::Tool.define(
        name: "employment.outreach_contact_create",
        description: "Add an inbound outreach contact. Email may be blank when contact_kind is other or linkedin_url is set (LinkedIn InMail uniqueness).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            full_name: { type: "string" },
            email: { type: "string", description: "Optional when kind=other or linkedin_url present" },
            contact_kind: Circles::Mcp::Support.string_enum(Employment::OutreachContact::KINDS),
            company_name: { type: "string" },
            linkedin_url: { type: "string" },
            notes: { type: "string" }
          },
          required: [ "full_name", "contact_kind", "company_name" ]
        }
      ) do |server_context:, **args|
        result = Employment::CreateOutreachContact.new.call(args)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.contact_json(result.contact))
      end

      OutreachContactUpdate = MCP::Tool.define(
        name: "employment.outreach_contact_update",
        description: "Patch outreach contact fields (narrow; never deletes).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string" },
            full_name: { type: "string" },
            email: { type: "string", description: "Optional when kind=other or linkedin_url present" },
            contact_kind: Circles::Mcp::Support.string_enum(Employment::OutreachContact::KINDS),
            company_name: { type: "string" },
            linkedin_url: { type: "string" },
            notes: { type: "string" }
          },
          required: [ "id" ]
        }
      ) do |id:, server_context:, **args|
        contact, err = Circles::Mcp::Support.find_or_error(Employment::OutreachContact, id)
        next err if err

        result = Employment::UpdateOutreachContact.new.call(contact, args)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.contact_json(result.contact))
      end

      LeadCreate = MCP::Tool.define(
        name: "employment.lead_create",
        description: "Log an inbound employment lead (OutreachOpportunity). Defaults: stage=inbound_new, source=manual. Optional stage includes lead.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            company_name: { type: "string" },
            role_title: { type: "string" },
            primary_contact_id: { type: "string" },
            stage: Circles::Mcp::Support.string_enum(
              Employment::OutreachOpportunity::STAGES,
              description: "Default inbound_new; lead is optional"
            ),
            source: Circles::Mcp::Support.string_enum(
              Employment::OutreachOpportunity::SOURCES,
              description: "Default manual"
            ),
            location: { type: "string" },
            salary_note: { type: "string" },
            jd_url: { type: "string" },
            notes: { type: "string" }
          },
          required: [ "company_name", "role_title", "primary_contact_id" ]
        }
      ) do |server_context:, **args|
        result = Employment::CreateOutreachOpportunity.new.call(args)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.opportunity_json(result.opportunity, detail: true))
      end

      LeadSetStage = MCP::Tool.define(
        name: "employment.lead_set_stage",
        description: "Move an employment lead (OutreachOpportunity) to a new stage. Prefer opportunity_id.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" },
            stage: Circles::Mcp::Support.string_enum(Employment::OutreachOpportunity::STAGES)
          },
          required: [ "stage" ]
        }
      ) do |id: nil, opportunity_id: nil, stage:, server_context:|
        opp, err = Circles::Mcp::Support.find_opportunity_or_error(id: id, opportunity_id: opportunity_id)
        next err if err

        result = Employment::UpdateOutreachOpportunity.new.call(opp, stage: stage)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.opportunity_json(result.opportunity, detail: true))
      end

      OutreachOpportunityCreate = MCP::Tool.define(
        name: "employment.outreach_opportunity_create",
        description: "Deprecated: use employment.lead_create instead. Log an inbound employment lead. Defaults: stage=inbound_new.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            company_name: { type: "string" },
            role_title: { type: "string" },
            primary_contact_id: { type: "string" },
            stage: Circles::Mcp::Support.string_enum(
              Employment::OutreachOpportunity::STAGES,
              description: "Default inbound_new; lead is optional"
            ),
            source: Circles::Mcp::Support.string_enum(
              Employment::OutreachOpportunity::SOURCES,
              description: "Default manual"
            ),
            location: { type: "string" },
            salary_note: { type: "string" },
            jd_url: { type: "string" },
            notes: { type: "string" }
          },
          required: [ "company_name", "role_title", "primary_contact_id" ]
        }
      ) do |server_context:, **args|
        LeadCreate.call(server_context: server_context, **args)
      end

      OutreachOpportunitySetStage = MCP::Tool.define(
        name: "employment.outreach_opportunity_set_stage",
        description: "Deprecated: use employment.lead_set_stage instead. Move an employment lead stage.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" },
            stage: Circles::Mcp::Support.string_enum(Employment::OutreachOpportunity::STAGES)
          },
          required: [ "stage" ]
        }
      ) do |id: nil, opportunity_id: nil, stage:, server_context:|
        LeadSetStage.call(id: id, opportunity_id: opportunity_id, stage: stage, server_context: server_context)
      end

      OutreachTouchLog = MCP::Tool.define(
        name: "employment.outreach_touch_log",
        description: "Log a touch on an outreach opportunity (never sends email). Prefer opportunity_id.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" },
            touch_type: Circles::Mcp::Support.string_enum(Employment::OutreachTouch::TYPES),
            notes: { type: "string" },
            contact_id: { type: "string" },
            touched_at: { type: "string" }
          },
          required: [ "touch_type", "notes" ]
        }
      ) do |id: nil, opportunity_id: nil, touch_type:, notes:, contact_id: nil, touched_at: nil, server_context:|
        opp, err = Circles::Mcp::Support.find_opportunity_or_error(id: id, opportunity_id: opportunity_id)
        next err if err

        result = Employment::LogOutreachTouch.new.call(
          opp, touch_type: touch_type, notes: notes, contact_id: contact_id, touched_at: touched_at
        )
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.touch_json(result.touch))
      end

      OutreachReminderCreate = MCP::Tool.define(
        name: "employment.outreach_reminder_create",
        description: "Create a pending outreach follow-up reminder; updates opportunity next_reminder_at. Prefer opportunity_id.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" },
            due_at: { type: "string", description: "ISO 8601 datetime with offset (required)" },
            notes: { type: "string", description: "Optional note/reason" },
            title: { type: "string", description: "Default Follow up" },
            contact_id: { type: "string", description: "Optional outreach contact id" }
          },
          required: [ "due_at" ]
        }
      ) do |id: nil, opportunity_id: nil, due_at:, notes: nil, title: nil, contact_id: nil, server_context:|
        opp, err = Circles::Mcp::Support.find_opportunity_or_error(id: id, opportunity_id: opportunity_id)
        next err if err

        result = Employment::CreateOutreachReminder.new.call(
          opp, due_at: due_at, title: title, notes: notes, contact_id: contact_id
        )
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.reminder_json(result.reminder).merge(
          notes: result.reminder.notes,
          next_reminder_at: opp.reload.next_reminder_at
        ))
      end

      OutreachReminderSnooze = MCP::Tool.define(
        name: "employment.outreach_reminder_snooze",
        description: "Snooze or reschedule a pending/snoozed reminder to a new due_at.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string" },
            due_at: { type: "string", description: "ISO 8601 datetime with offset (required)" }
          },
          required: [ "id", "due_at" ]
        }
      ) do |id:, due_at:, server_context:|
        reminder, err = Circles::Mcp::Support.find_or_error(Employment::OutreachReminder, id)
        next err if err

        result = Employment::SnoozeOutreachReminder.new.call(reminder, due_at: due_at)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.reminder_json(result.reminder).merge(
          next_reminder_at: result.reminder.opportunity.reload.next_reminder_at
        ))
      end

      OutreachReminderComplete = MCP::Tool.define(
        name: "employment.outreach_reminder_complete",
        description: "Mark an outreach reminder done.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: { id: { type: "string" } },
          required: [ "id" ]
        }
      ) do |id:, server_context:|
        reminder, err = Circles::Mcp::Support.find_or_error(Employment::OutreachReminder, id)
        next err if err

        result = Employment::CompleteOutreachReminder.new.call(reminder)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.reminder_json(result.reminder).merge(
          completed_at: result.reminder.completed_at, status: result.reminder.status,
          next_reminder_at: result.reminder.opportunity.reload.next_reminder_at
        ))
      end

      CommitmentCreate = MCP::Tool.define(
        name: "employment.commitment_create",
        description: "Create an open lead-side commitment (promise). Prefer opportunity_id. Does not schedule reminders.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Lead/opportunity UUID (preferred)" },
            owner_kind: Circles::Mcp::Support.string_enum(Employment::Commitment::OWNER_KINDS),
            description: { type: "string" },
            due_at: { type: "string", description: "ISO 8601 datetime" },
            contact_id: { type: "string", description: "Required when owner_kind is contact" }
          },
          required: [ "owner_kind", "description", "due_at" ]
        }
      ) do |id: nil, opportunity_id: nil, owner_kind:, description:, due_at:, contact_id: nil, server_context:|
        opp, err = Circles::Mcp::Support.find_opportunity_or_error(id: id, opportunity_id: opportunity_id)
        next err if err
        result = Employment::CreateCommitment.new.call(
          opp, owner_kind: owner_kind, description: description, due_at: due_at, contact_id: contact_id
        )
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.commitment_json(result.commitment))
      end

      CommitmentComplete = MCP::Tool.define(
        name: "employment.commitment_complete",
        description: "Complete an open commitment: outcome fulfilled→done or broken. Does not touch reminder cadence.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string" },
            outcome: Circles::Mcp::Support.string_enum(%w[fulfilled broken])
          },
          required: [ "id", "outcome" ]
        }
      ) do |id:, outcome:, server_context:|
        cmt, err = Circles::Mcp::Support.find_or_error(Employment::Commitment, id)
        next err if err
        result = Employment::CompleteCommitment.new.call(cmt, outcome: outcome)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.commitment_json(result.commitment))
      end

      ApplyLogCreateBatch = MCP::Tool.define(
        name: "employment.apply_log_create_batch",
        description: "Bulk-create application logs. Returns per-item errors without isError for mixed batches.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            applications: {
              type: "array",
              items: {
                type: "object",
                properties: {
                  company_name: { type: "string" },
                  role_title: { type: "string" },
                  ats_provider: Circles::Mcp::Support.string_enum(Employment::Application::PROVIDERS),
                  resume_variant: { type: "string", description: "Catalog key e.g. swe / fde" },
                  status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES),
                  jd_url: { type: "string" },
                  source: { type: "string" },
                  location: { type: "string" },
                  salary_note: { type: "string" },
                  notes: { type: "string" },
                  cover_variant: { type: "string" },
                  outreach_opportunity_id: { type: "string" }
                },
                required: [ "company_name", "role_title", "ats_provider", "resume_variant", "jd_url" ]
              }
            }
          },
          required: [ "applications" ]
        }
      ) do |server_context:, **args|
        apps = args[:applications].to_a.map { |a| a.transform_keys(&:to_sym) }
        result = Employment::BulkCreateApplications.new.call(applications: apps)

        # Top-level failure: no creates, error present, no per-item errors
        if result.error && result.created.empty? && result.errors.empty?
          next Circles::Mcp::Support.json_error(result.error)
        end

        Circles::Mcp::Support.json_ok({
          created: result.created.map { |a| Circles::Mcp::EmploymentReadTools.application_json(a, detail: true) },
          errors: result.errors,
          summary: {
            total: apps.size,
            created_count: result.created.size,
            error_count: result.errors.size
          }
        })
      end

      ApplyLogUpdateStatusBatch = MCP::Tool.define(
        name: "employment.apply_log_update_status_batch",
        description: "Bulk-update Apply log status/next_action fields. Mixed batches return per-item errors without top-level isError.",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            updates: {
              type: "array",
              items: {
                type: "object",
                properties: {
                  id: { type: "string" },
                  status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES),
                  next_action: { type: "string" },
                  next_action_at: { type: "string" },
                  notes: { type: "string" }
                },
                required: [ "id" ]
              }
            }
          },
          required: [ "updates" ]
        }
      ) do |server_context:, **args|
        items = args[:updates].to_a.map { |u| u.transform_keys(&:to_sym) }
        result = Employment::BulkUpdateApplicationStatuses.new.call(updates: items)
        if result.error && result.updated.empty? && result.errors.empty?
          next Circles::Mcp::Support.json_error(result.error)
        end

        Circles::Mcp::Support.json_ok({
          updated: result.updated.map { |a| Circles::Mcp::EmploymentReadTools.application_json(a, detail: true) },
          errors: result.errors,
          summary: {
            total: items.size,
            updated_count: result.updated.size,
            error_count: result.errors.size
          }
        })
      end

      InterviewProcessCreateFromLead = MCP::Tool.define(
        name: "employment.interview_process_create_from_lead",
        description: "Convert lead → interview process (cancels open reminders).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: { properties: { lead_id: { type: "string" } }, required: [ "lead_id" ] }
      ) do |lead_id:, server_context:|
        lead, err = Circles::Mcp::Support.find_or_error(Employment::OutreachOpportunity, lead_id)
        next err if err
        result = Employment::ConvertLeadToInterviewProcess.new.call(lead)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.process_json(result.process, detail: true))
      end

      InterviewProcessCreateFromApplication = MCP::Tool.define(
        name: "employment.interview_process_create_from_application",
        description: "Convert application → interview process (status=interview; clear next_action*).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: { properties: { application_id: { type: "string" } }, required: [ "application_id" ] }
      ) do |application_id:, server_context:|
        app, err = Circles::Mcp::Support.find_or_error(Employment::Application, application_id)
        next err if err
        result = Employment::ConvertApplicationToInterviewProcess.new.call(app)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.process_json(result.process, detail: true))
      end

      InterviewStageUpdate = MCP::Tool.define(
        name: "employment.interview_stage_update",
        description: "Update an interview stage (status/scheduled_at/outcome/notes/interviewer).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string" },
            status: Circles::Mcp::Support.string_enum(Employment::InterviewStage::STATUSES),
            scheduled_at: { type: "string" },
            outcome: { type: "string" },
            notes: { type: "string" },
            interviewer_contact_id: { type: "string" },
            label: { type: "string" }
          },
          required: [ "id" ]
        }
      ) do |id:, server_context:, **args|
        stage, err = Circles::Mcp::Support.find_or_error(Employment::InterviewStage, id)
        next err if err
        result = Employment::UpdateInterviewStage.new.call(stage, args)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.stage_json(result.stage))
      end

      BoardJobsUpdateStatus = MCP::Tool.define(
        name: "employment.board_jobs_update_status",
        description: "Update an Employment::Job row on the board discover/triage pipeline (jobs table). Not Apply log (Application) and not Outreach CRM (contacts, opportunities, reminders).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            job_id: { type: "string" },
            status: { type: "string" }
          },
          required: [ "job_id", "status" ]
        }
      ) do |job_id:, status:, server_context:|
        job, err = Circles::Mcp::Support.find_or_error(Employment::Job, job_id)
        next err if err

        begin
          updated = Employment::PipelineUpdate.new.call(job, status: status)
          Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.job_json(updated, detail: true))
        rescue ArgumentError => e
          Circles::Mcp::Support.json_error(e.message)
        end
      end

      PipelineUpdateStatus = MCP::Tool.define(
        name: "employment.pipeline_update_status",
        description: "Deprecated: use employment.board_jobs_update_status instead. Update an Employment::Job row on the board discover/triage pipeline (jobs table). Not Apply log (Application) and not Outreach CRM (contacts, opportunities, reminders).",
        annotations: WRITE_ANNOTATIONS,
        input_schema: {
          properties: {
            job_id: { type: "string" },
            status: { type: "string" }
          },
          required: [ "job_id", "status" ]
        }
      ) do |job_id:, status:, server_context:|
        BoardJobsUpdateStatus.call(job_id: job_id, status: status, server_context: server_context)
      end

      ALL = [
        ApplyLogCreate, ApplyLogCreateBatch, ApplyLogUpdateStatus, ApplyLogUpdateStatusBatch,
        OutreachContactCreate, OutreachContactUpdate, LeadCreate, LeadSetStage, OutreachOpportunityCreate, OutreachOpportunitySetStage,
        OutreachTouchLog, OutreachReminderCreate, OutreachReminderSnooze, OutreachReminderComplete,
        CommitmentCreate, CommitmentComplete,
        InterviewProcessCreateFromLead, InterviewProcessCreateFromApplication, InterviewStageUpdate,
        BoardJobsUpdateStatus, PipelineUpdateStatus
      ].freeze
    end
  end
end
