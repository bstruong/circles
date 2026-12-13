# frozen_string_literal: true

module Circles
  module Mcp
    # v1 Employment MCP read tools (Apply log, Outreach CRM, board pipeline).
    module EmploymentReadTools
      READ_ANNOTATIONS = {
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      }.freeze

      APPLY_LOG_LIST_ARGS = %i[
        status limit q cursor sort_by sort_dir
        applied_after applied_before created_after created_before
        source ats_provider resume_variant jd_url
      ].freeze

      ApplyLogList = MCP::Tool.define(
        name: "employment.apply_log_list",
        description: "List Apply log rows. Keyset cursor/next_cursor (no page/offset). Exact filters: source, ats_provider, resume_variant (catalog_key), jd_url. Date-only created_* use America/Los_Angeles day bounds.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES, description: "Application status filter"),
            limit: { type: "integer", description: "Max rows (default 25, max 100)" },
            q: { type: "string", description: "Substring match on company_name or role_title" },
            cursor: { type: "string", description: "Opaque next_cursor from a prior page" },
            sort_by: Circles::Mcp::Support.string_enum(Circles::Mcp::ApplyLogQuery::SORTS, description: "Default updated_at"),
            sort_dir: Circles::Mcp::Support.string_enum(%w[asc desc], description: "Default desc"),
            applied_after: { type: "string", description: "Inclusive applied_on >= YYYY-MM-DD" },
            applied_before: { type: "string", description: "Inclusive applied_on <= YYYY-MM-DD" },
            created_after: { type: "string", description: "created_at lower bound (YYYY-MM-DD Pacific or ISO-8601)" },
            created_before: { type: "string", description: "created_at upper bound (YYYY-MM-DD Pacific or ISO-8601)" },
            source: { type: "string", description: "Exact match on source" },
            ats_provider: Circles::Mcp::Support.string_enum(Employment::Application::PROVIDERS, description: "Exact match on ats_provider"),
            resume_variant: { type: "string", description: "Exact match on resume document catalog_key" },
            jd_url: { type: "string", description: "Exact match on jd_url (dedupe)" }
          }
        }
      ) do |server_context:, **args|
        err = Circles::Mcp::Support.reject_unknown_args(args, APPLY_LOG_LIST_ARGS)
        next err if err

        sort_by, sort_dir, err = Circles::Mcp::ApplyLogQuery.normalize_sort(args[:sort_by], args[:sort_dir])
        next err if err
        scope, err = Circles::Mcp::ApplyLogQuery.filtered_scope(args)
        next err if err
        rows, next_cursor, err = Circles::Mcp::ApplyLogQuery.page(
          scope.includes(:resume_document),
          cursor: args[:cursor], sort_by: sort_by, sort_dir: sort_dir, limit: args[:limit]
        )
        next err if err

        lim = Circles::Mcp::Support.clamp_limit(args[:limit], max: Circles::Mcp::ApplyLogQuery::LIST_MAX)
        Circles::Mcp::Support.json_ok(
          applications: rows.map { |a| Circles::Mcp::EmploymentReadTools.application_json(a) },
          next_cursor: next_cursor, limit: lim, sort_by: sort_by, sort_dir: sort_dir
        )
      end

      ApplyLogGet = MCP::Tool.define(
        name: "employment.apply_log_get",
        description: "Fetch one Apply log row by id.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: { id: { type: "string", description: "Application UUID" } },
          required: [ "id" ]
        }
      ) do |id:, server_context:|
        app, err = Circles::Mcp::Support.find_or_error(Employment::Application, id)
        next err if err

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.application_json(app, detail: true))
      end

      APPLY_LOG_SUMMARY_ARGS = %i[
        status q applied_after applied_before created_after created_before group_by_day_field
        source ats_provider resume_variant jd_url
      ].freeze

      ApplyLogSummary = MCP::Tool.define(
        name: "employment.apply_log_summary",
        description: "Count Apply log rows (total, by_status, by_day, by_source, by_ats_provider). Same filters as list minus paging/sort. Date-only created_* use America/Los_Angeles.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          type: "object",
          additionalProperties: false,
          properties: {
            status: Circles::Mcp::Support.string_enum(Employment::Application::STATUSES),
            q: { type: "string", description: "Substring match on company_name or role_title" },
            applied_after: { type: "string", description: "Inclusive applied_on >= YYYY-MM-DD" },
            applied_before: { type: "string", description: "Inclusive applied_on <= YYYY-MM-DD" },
            created_after: { type: "string", description: "created_at lower bound (YYYY-MM-DD Pacific or ISO-8601)" },
            created_before: { type: "string", description: "created_at upper bound (YYYY-MM-DD Pacific or ISO-8601)" },
            group_by_day_field: Circles::Mcp::Support.string_enum(%w[applied_on created_at], description: "Default applied_on"),
            source: { type: "string", description: "Exact match on source" },
            ats_provider: Circles::Mcp::Support.string_enum(Employment::Application::PROVIDERS, description: "Exact match on ats_provider"),
            resume_variant: { type: "string", description: "Exact match on resume document catalog_key" },
            jd_url: { type: "string", description: "Exact match on jd_url" }
          }
        }
      ) do |server_context:, **args|
        err = Circles::Mcp::Support.reject_unknown_args(args, APPLY_LOG_SUMMARY_ARGS)
        next err if err

        scope, err = Circles::Mcp::ApplyLogQuery.filtered_scope(args)
        next err if err
        payload, err = Circles::Mcp::ApplyLogQuery.summarize(scope, group_by_day_field: args[:group_by_day_field])
        next err if err
        Circles::Mcp::Support.json_ok(payload)
      end

      OutreachContactsList = MCP::Tool.define(
        name: "employment.outreach_contacts_list",
        description: "List outreach contacts (filter by kind / name-email-company substring).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            contact_kind: Circles::Mcp::Support.string_enum(Employment::OutreachContact::KINDS),
            limit: { type: "integer" },
            q: { type: "string" }
          }
        }
      ) do |contact_kind: nil, limit: nil, q: nil, server_context:|
        scope = Employment::OutreachContact.order(last_touched_at: :desc)
        scope = scope.where(contact_kind: contact_kind) if contact_kind.present?
        scope = Circles::Mcp::Support.like_q(scope, q, "full_name", "email", "company_name")
        rows = scope.limit(Circles::Mcp::Support.clamp_limit(limit)).map { |c| Circles::Mcp::EmploymentReadTools.contact_json(c) }
        Circles::Mcp::Support.json_ok({ contacts: rows })
      end

      OutreachContactGet = MCP::Tool.define(
        name: "employment.outreach_contact_get",
        description: "One outreach contact plus open opportunity ids where they are primary.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: { id: { type: "string" } },
          required: [ "id" ]
        }
      ) do |id:, server_context:|
        contact, err = Circles::Mcp::Support.find_or_error(Employment::OutreachContact, id)
        next err if err

        open_ids = Employment::OutreachOpportunity.open.where(primary_contact_id: contact.id).order(:created_at).pluck(:id)
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.contact_json(contact).merge(open_opportunity_ids: open_ids))
      end

      LeadList = MCP::Tool.define(
        name: "employment.lead_list",
        description: "List employment leads (OutreachOpportunity rows; open by default; optional stage filter).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            stage: Circles::Mcp::Support.string_enum(Employment::OutreachOpportunity::STAGES),
            open_only: { type: "boolean", description: "Default true" },
            limit: { type: "integer" }
          }
        }
      ) do |stage: nil, open_only: true, limit: nil, server_context:|
        scope = Employment::OutreachOpportunity.order(last_touched_at: :desc)
        open_only = true if open_only.nil?
        scope = scope.open if open_only
        scope = scope.where(stage: stage) if stage.present?
        rows = scope.includes(:primary_contact, :touches)
          .limit(Circles::Mcp::Support.clamp_limit(limit))
          .map { |o| Circles::Mcp::EmploymentReadTools.opportunity_json(o, detail: false) }
        Circles::Mcp::Support.json_ok({ opportunities: rows })
      end

      LeadGet = MCP::Tool.define(
        name: "employment.lead_get",
        description: "One employment lead (OutreachOpportunity) with recent touches and pending/snoozed reminders. Prefer opportunity_id.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" }
          },
          required: []
        }
      ) do |id: nil, opportunity_id: nil, server_context:|
        opp, err = Circles::Mcp::Support.find_opportunity_or_error(id: id, opportunity_id: opportunity_id)
        next err if err

        touches = opp.touches.order(touched_at: :desc).limit(10).map { |t| Circles::Mcp::EmploymentReadTools.touch_json(t) }
        reminders = opp.reminders.pending_or_snoozed.order(:due_at).map { |r| Circles::Mcp::EmploymentReadTools.reminder_json(r) }
        Circles::Mcp::Support.json_ok(
          Circles::Mcp::EmploymentReadTools.opportunity_json(opp, detail: true).merge(touches: touches, reminders: reminders)
        )
      end

      # Deprecated aliases — prefer lead_* primaries.
      OutreachOpportunitiesList = MCP::Tool.define(
        name: "employment.outreach_opportunities_list",
        description: "Deprecated: use employment.lead_list instead. List employment leads (open by default; optional stage filter).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            stage: Circles::Mcp::Support.string_enum(Employment::OutreachOpportunity::STAGES),
            open_only: { type: "boolean", description: "Default true" },
            limit: { type: "integer" }
          }
        }
      ) do |stage: nil, open_only: true, limit: nil, server_context:|
        LeadList.call(stage: stage, open_only: open_only, limit: limit, server_context: server_context)
      end

      OutreachOpportunityGet = MCP::Tool.define(
        name: "employment.outreach_opportunity_get",
        description: "Deprecated: use employment.lead_get instead. One lead with touches and reminders. Prefer opportunity_id.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            id: { type: "string", description: "Legacy key — prefer opportunity_id" },
            opportunity_id: { type: "string", description: "Opportunity UUID (preferred over id)" }
          },
          required: []
        }
      ) do |id: nil, opportunity_id: nil, server_context:|
        LeadGet.call(id: id, opportunity_id: opportunity_id, server_context: server_context)
      end

      OutreachRemindersDue = MCP::Tool.define(
        name: "employment.outreach_reminders_due",
        description: "Pending/snoozed reminders with due_at at or before now + N hours (default 72), which includes overdue rows (due_at at or before now). Pass overdue_only: true to return only overdue rows (due_at at or before now, still within pending/snoozed).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            within_hours: { type: "integer", description: "Default 72" },
            limit: { type: "integer" },
            overdue_only: { type: "boolean", description: "Default false. When true, return only overdue pending/snoozed reminders (due_at at or before now)" }
          }
        }
      ) do |within_hours: nil, limit: nil, overdue_only: false, server_context:|
        hours = Integer(within_hours, exception: false) || 72
        hours = 72 if hours <= 0
        overdue_only = false if overdue_only.nil?
        overdue = overdue_only
        scope = Employment::OutreachReminder.pending_or_snoozed
        if overdue
          scope = scope.where("due_at <= ?", Time.current)
        else
          horizon = Time.current + hours.hours
          scope = scope.where("due_at <= ?", horizon)
        end
        rows = scope.order(:due_at)
          .limit(Circles::Mcp::Support.clamp_limit(limit))
          .map { |r| Circles::Mcp::EmploymentReadTools.reminder_json(r) }
        Circles::Mcp::Support.json_ok({ reminders: rows, within_hours: hours, overdue_only: overdue })
      end

      CommitmentsList = MCP::Tool.define(
        name: "employment.commitments_list",
        description: "List lead-side commitments (default status open). Optional opportunity_id, status, owner_kind filters.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            opportunity_id: { type: "string" },
            status: Circles::Mcp::Support.string_enum(Employment::Commitment::STATUSES),
            owner_kind: Circles::Mcp::Support.string_enum(Employment::Commitment::OWNER_KINDS),
            limit: { type: "integer" }
          }
        }
      ) do |opportunity_id: nil, status: nil, owner_kind: nil, limit: nil, server_context:|
        scope = Employment::Commitment.order(:due_at)
        scope = scope.where(outreach_opportunity_id: opportunity_id) if opportunity_id.present?
        scope = scope.where(status: status.presence || "open")
        scope = scope.where(owner_kind: owner_kind) if owner_kind.present?
        rows = scope.limit(Circles::Mcp::Support.clamp_limit(limit))
          .map { |c| Circles::Mcp::EmploymentReadTools.commitment_json(c) }
        Circles::Mcp::Support.json_ok({ commitments: rows })
      end

      CommitmentGet = MCP::Tool.define(
        name: "employment.commitment_get",
        description: "Fetch one lead-side commitment by id.",
        annotations: READ_ANNOTATIONS,
        input_schema: { properties: { id: { type: "string" } }, required: [ "id" ] }
      ) do |id:, server_context:|
        cmt, err = Circles::Mcp::Support.find_or_error(Employment::Commitment, id)
        next err if err
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.commitment_json(cmt))
      end

      CommitmentsOverdue = MCP::Tool.define(
        name: "employment.commitments_overdue",
        description: "Return open commitments past their due_at date, sorted most-overdue first. Optional owner filter: 'self', 'contact', or blank/both. Contact-owned rows get a nudge reminder (idempotent); self-owned rows are listed only.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            owner: Circles::Mcp::Support.string_enum(%w[self contact], description: "Filter by owner_kind; blank or 'both' returns all")
          }
        }
      ) do |owner: nil, server_context:|
        result = Employment::CommitmentsOverdue.new.call(owner: owner)
        next Circles::Mcp::Support.json_error(result.error) unless result.ok?

        Circles::Mcp::Support.json_ok({ commitments: result.commitments, owner: owner.presence || "both" })
      end

      BoardJobsList = MCP::Tool.define(
        name: "employment.board_jobs_list",
        description: "List Employment::Job rows from the board discover/triage pipeline (jobs table). Not an error when empty — returns `{ jobs: [] }`. Distinct from Apply log (Employment::Application) and Outreach CRM (contacts, opportunities, reminders, touches).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            status: { type: "string" },
            label: { type: "string" },
            limit: { type: "integer" }
          }
        }
      ) do |status: nil, label: nil, limit: nil, server_context:|
        scope = Employment::Job.order(updated_at: :desc)
        scope = scope.where(status: status) if status.present?
        scope = scope.where(label: label) if label.present?
        rows = scope.limit(Circles::Mcp::Support.clamp_limit(limit)).map { |j| Circles::Mcp::EmploymentReadTools.job_json(j) }
        Circles::Mcp::Support.json_ok({ jobs: rows })
      end

      BoardJobsGet = MCP::Tool.define(
        name: "employment.board_jobs_get",
        description: "Fetch one Employment::Job row from the board discover/triage pipeline by id (jobs table). Not Apply log and not Outreach CRM.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: { id: { type: "string" } },
          required: [ "id" ]
        }
      ) do |id:, server_context:|
        job, err = Circles::Mcp::Support.find_or_error(Employment::Job, id)
        next err if err

        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.job_json(job, detail: true))
      end

      InterviewProcessList = MCP::Tool.define(
        name: "employment.interview_process_list",
        description: "List interview processes (optional status filter).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            status: Circles::Mcp::Support.string_enum(Employment::InterviewProcess::STATUSES),
            limit: { type: "integer" }
          }
        }
      ) do |status: nil, limit: nil, server_context:|
        scope = Employment::InterviewProcess.order(converted_at: :desc)
        scope = scope.where(status: status) if status.present?
        rows = scope.limit(Circles::Mcp::Support.clamp_limit(limit))
          .map { |p| Circles::Mcp::EmploymentReadTools.process_json(p) }
        Circles::Mcp::Support.json_ok({ interview_processes: rows })
      end

      InterviewProcessGet = MCP::Tool.define(
        name: "employment.interview_process_get",
        description: "Fetch one interview process with ordered stages.",
        annotations: READ_ANNOTATIONS,
        input_schema: { properties: { id: { type: "string" } }, required: [ "id" ] }
      ) do |id:, server_context:|
        process, err = Circles::Mcp::Support.find_or_error(Employment::InterviewProcess, id)
        next err if err
        Circles::Mcp::Support.json_ok(Circles::Mcp::EmploymentReadTools.process_json(process, detail: true))
      end

      # Deprecated aliases — prefer board_jobs_* primaries.
      PipelineList = MCP::Tool.define(
        name: "employment.pipeline_list",
        description: "Deprecated: use employment.board_jobs_list instead. List Employment::Job rows from the board discover/triage pipeline (jobs table). Not an error when empty — returns `{ jobs: [] }`. Distinct from Apply log (Employment::Application) and Outreach CRM (contacts, opportunities, reminders, touches).",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: {
            status: { type: "string" },
            label: { type: "string" },
            limit: { type: "integer" }
          }
        }
      ) do |status: nil, label: nil, limit: nil, server_context:|
        BoardJobsList.call(status: status, label: label, limit: limit, server_context: server_context)
      end

      PipelineGet = MCP::Tool.define(
        name: "employment.pipeline_get",
        description: "Deprecated: use employment.board_jobs_get instead. Fetch one Employment::Job row from the board discover/triage pipeline by id (jobs table). Not Apply log and not Outreach CRM.",
        annotations: READ_ANNOTATIONS,
        input_schema: {
          properties: { id: { type: "string" } },
          required: [ "id" ]
        }
      ) do |id:, server_context:|
        BoardJobsGet.call(id: id, server_context: server_context)
      end

      ALL = [
        ApplyLogList, ApplyLogGet, ApplyLogSummary,
        OutreachContactsList, OutreachContactGet,
        LeadList, LeadGet, OutreachOpportunitiesList, OutreachOpportunityGet, OutreachRemindersDue,
        CommitmentsList, CommitmentGet, CommitmentsOverdue,
        BoardJobsList, BoardJobsGet,
        PipelineList, PipelineGet,
        InterviewProcessList, InterviewProcessGet
      ].freeze

      module_function

      def application_json(app, detail: false)
        data = {
          id: app.id, company_name: app.company_name, role_title: app.role_title,
          status: app.status, ats_provider: app.ats_provider, applied_on: app.applied_on,
          jd_url: app.jd_url, source: app.source,
          resume_variant: app.resume_document&.catalog_key,
          next_action: app.next_action, next_action_at: app.next_action_at,
          outreach_opportunity_id: app.outreach_opportunity_id
        }
        return data unless detail

        data.merge(
          location: app.location,
          salary_note: app.salary_note, notes: app.notes, last_touched_at: app.last_touched_at,
          resume_document_id: app.resume_document_id, cover_document_id: app.cover_document_id
        )
      end

      def contact_json(contact)
        {
          id: contact.id, full_name: contact.full_name, email: contact.email,
          contact_kind: contact.contact_kind, company_name: contact.company_name,
          linkedin_url: contact.linkedin_url, notes: contact.notes,
          last_touched_at: contact.last_touched_at
        }
      end

      def opportunity_json(opp, detail: false)
        raw_notes = opp.notes
        notes_length = raw_notes&.length || 0
        truncated = notes_length > 200
        data = {
          id: opp.id, company_name: opp.company_name, role_title: opp.role_title,
          stage: opp.stage, source: opp.source, primary_contact_id: opp.primary_contact_id,
          last_touched_at: opp.last_touched_at, next_reminder_at: opp.next_reminder_at,
          location: opp.location, salary_note: opp.salary_note,
          touch_count: opp.touches.size,
          primary_contact_name: opp.primary_contact&.full_name,
          notes_length: notes_length,
          notes_truncated: truncated,
          notes: Circles::Mcp::Support.truncate_text(raw_notes, limit: 200)
        }
        return data unless detail

        data.merge(
          jd_url: opp.jd_url,
          notes: raw_notes,
          notes_truncated: false,
          closed_at: opp.closed_at
        )
      end

      def touch_json(touch)
        {
          id: touch.id, touch_type: touch.touch_type, notes: touch.notes,
          touched_at: touch.touched_at, outreach_contact_id: touch.outreach_contact_id
        }
      end

      def reminder_json(reminder)
        {
          id: reminder.id, outreach_opportunity_id: reminder.outreach_opportunity_id,
          title: reminder.title, due_at: reminder.due_at, status: reminder.status,
          snooze_until: reminder.snooze_until
        }
      end

      def commitment_json(cmt)
        {
          id: cmt.id, outreach_opportunity_id: cmt.outreach_opportunity_id,
          outreach_contact_id: cmt.outreach_contact_id, owner_kind: cmt.owner_kind,
          description: cmt.description, due_at: cmt.due_at, status: cmt.status
        }
      end

      def job_json(job, detail: false)
        data = {
          id: job.id, title: job.title, status: job.status, label: job.label,
          score: job.score, ats_board_id: job.ats_board_id, external_id: job.external_id
        }
        return data unless detail

        data.merge(
          location: job.location, url: job.url, remote: job.remote,
          description: job.description, rationale: job.rationale,
          next_action_at: job.next_action_at, last_seen_at: job.last_seen_at
        )
      end

      def process_json(process, detail: false)
        data = {
          id: process.id, company_name: process.company_name, role_title: process.role_title,
          status: process.status, source_lead_id: process.source_lead_id,
          source_application_id: process.source_application_id,
          board_job_id: process.board_job_id, converted_at: process.converted_at
        }
        return data unless detail
        data.merge(stages: process.stages.map { |s| stage_json(s) })
      end

      def stage_json(stage)
        {
          id: stage.id, position: stage.position, stage_kind: stage.stage_kind, label: stage.label,
          status: stage.status, scheduled_at: stage.scheduled_at, outcome: stage.outcome,
          notes: stage.notes, interviewer_contact_id: stage.interviewer_contact_id
        }
      end
    end
  end
end
