# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_14_002000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.uuid "record_id", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "ats_assists", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "source_url", null: false
    t.string "canonical_url"
    t.string "ats_provider"
    t.string "company_name"
    t.string "role_title"
    t.uuid "job_id"
    t.string "status", default: "pending", null: false
    t.text "jd_text"
    t.jsonb "questions", default: [], null: false
    t.text "prompt_package"
    t.jsonb "raw_extract"
    t.text "error_message"
    t.datetime "hydrated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "dismissed_at"
    t.index ["canonical_url"], name: "index_ats_assists_on_canonical_url", unique: true, where: "(canonical_url IS NOT NULL)"
    t.index ["dismissed_at"], name: "index_ats_assists_on_dismissed_at"
    t.index ["job_id"], name: "index_ats_assists_on_job_id"
    t.index ["status"], name: "index_ats_assists_on_status"
  end

  create_table "ats_boards", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "ats", null: false
    t.string "board_token"
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "client_leads", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "company"
    t.string "source"
    t.string "stage", default: "new", null: false
    t.text "need_notes"
    t.datetime "last_touched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "conference_connections", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "conference_event_id", null: false
    t.string "name", null: false
    t.string "company"
    t.string "profile_url"
    t.string "relationship_notes"
    t.string "cadence", default: "monthly", null: false
    t.datetime "last_touched_at"
    t.datetime "next_touch_due"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conference_event_id"], name: "index_conference_connections_on_conference_event_id"
  end

  create_table "conference_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.date "starts_on"
    t.string "location"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "conference_touches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "conference_connection_id", null: false
    t.string "touch_type", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conference_connection_id"], name: "index_conference_touches_on_conference_connection_id"
  end

  create_table "employment_applications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "company_name", null: false
    t.string "role_title", null: false
    t.string "jd_url", null: false
    t.string "ats_provider"
    t.string "status", default: "saved", null: false
    t.string "source"
    t.date "applied_on"
    t.datetime "last_touched_at"
    t.datetime "next_action_at"
    t.string "next_action"
    t.string "location"
    t.string "salary_note"
    t.text "notes"
    t.uuid "ats_assist_id"
    t.uuid "job_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "resume_document_id", null: false
    t.uuid "cover_document_id"
    t.uuid "outreach_opportunity_id"
    t.index ["applied_on"], name: "index_employment_applications_on_applied_on"
    t.index ["ats_assist_id"], name: "index_employment_applications_on_ats_assist_id", unique: true, where: "(ats_assist_id IS NOT NULL)"
    t.index ["ats_provider"], name: "index_employment_applications_on_ats_provider"
    t.index ["cover_document_id"], name: "index_employment_applications_on_cover_document_id"
    t.index ["created_at"], name: "index_employment_applications_on_created_at"
    t.index ["jd_url"], name: "index_employment_applications_on_jd_url", unique: true
    t.index ["job_id"], name: "index_employment_applications_on_job_id"
    t.index ["outreach_opportunity_id"], name: "index_employment_applications_on_outreach_opportunity_id"
    t.index ["resume_document_id"], name: "index_employment_applications_on_resume_document_id"
    t.index ["source"], name: "index_employment_applications_on_source"
    t.index ["status"], name: "index_employment_applications_on_status"
    t.index ["updated_at"], name: "index_employment_applications_on_updated_at"
  end

  create_table "employment_commitments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "outreach_opportunity_id", null: false
    t.uuid "outreach_contact_id"
    t.string "owner_kind", null: false
    t.text "description", null: false
    t.datetime "due_at", null: false
    t.string "status", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["due_at"], name: "index_employment_commitments_on_due_at"
    t.index ["outreach_contact_id"], name: "index_employment_commitments_on_outreach_contact_id"
    t.index ["outreach_opportunity_id"], name: "index_employment_commitments_on_outreach_opportunity_id"
    t.index ["status"], name: "index_employment_commitments_on_status"
  end

  create_table "employment_documents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "kind", null: false
    t.string "label", null: false
    t.string "fingerprint", null: false
    t.string "source", null: false
    t.string "catalog_key"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_key"], name: "index_employment_documents_on_catalog_key", unique: true, where: "(catalog_key IS NOT NULL)"
    t.index ["fingerprint"], name: "index_employment_documents_on_fingerprint", unique: true
    t.index ["kind"], name: "index_employment_documents_on_kind"
  end

  create_table "employment_interview_processes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "company_name", null: false
    t.string "role_title", null: false
    t.string "status", default: "active", null: false
    t.uuid "source_lead_id"
    t.uuid "source_application_id"
    t.text "origin_rationale"
    t.uuid "stage_template_id"
    t.uuid "board_job_id"
    t.datetime "converted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["board_job_id"], name: "index_employment_interview_processes_on_board_job_id"
    t.index ["source_application_id"], name: "index_employment_interview_processes_on_source_application_id"
    t.index ["source_lead_id"], name: "index_employment_interview_processes_on_source_lead_id"
    t.index ["stage_template_id"], name: "index_employment_interview_processes_on_stage_template_id"
    t.check_constraint "source_lead_id IS NOT NULL AND source_application_id IS NULL OR source_lead_id IS NULL AND source_application_id IS NOT NULL", name: "interview_processes_source_xor"
  end

  create_table "employment_interview_stages", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "interview_process_id", null: false
    t.integer "position", null: false
    t.string "stage_kind", null: false
    t.string "label", null: false
    t.string "status", default: "planned", null: false
    t.datetime "scheduled_at"
    t.string "outcome"
    t.text "notes"
    t.uuid "interviewer_contact_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["interview_process_id", "position"], name: "index_interview_stages_on_process_and_position", unique: true
    t.index ["interviewer_contact_id"], name: "index_employment_interview_stages_on_interviewer_contact_id"
  end

  create_table "employment_outreach_contacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "full_name", null: false
    t.string "email"
    t.string "contact_kind", null: false
    t.string "company_name", null: false
    t.string "linkedin_url"
    t.text "notes"
    t.datetime "last_touched_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((email)::text)", name: "index_employment_outreach_contacts_on_lower_email", unique: true
  end

  create_table "employment_outreach_opportunities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "company_name", null: false
    t.string "role_title", null: false
    t.string "stage", default: "inbound_new", null: false
    t.string "source", null: false
    t.uuid "primary_contact_id", null: false
    t.string "location"
    t.string "salary_note"
    t.string "jd_url"
    t.text "notes"
    t.datetime "next_reminder_at"
    t.datetime "last_touched_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["primary_contact_id"], name: "index_employment_outreach_opportunities_on_primary_contact_id"
    t.index ["stage"], name: "index_employment_outreach_opportunities_on_stage"
  end

  create_table "employment_outreach_reminders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "outreach_opportunity_id", null: false
    t.string "title", null: false
    t.datetime "due_at", null: false
    t.string "status", default: "pending", null: false
    t.datetime "snooze_until"
    t.datetime "completed_at"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "source_commitment_id"
    t.index ["due_at"], name: "index_employment_outreach_reminders_on_due_at"
    t.index ["outreach_opportunity_id"], name: "index_employment_outreach_reminders_on_outreach_opportunity_id"
    t.index ["source_commitment_id"], name: "index_reminders_one_open_nudge_per_commitment", unique: true, where: "((source_commitment_id IS NOT NULL) AND ((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('snoozed'::character varying)::text])))"
    t.index ["status"], name: "index_employment_outreach_reminders_on_status"
  end

  create_table "employment_outreach_touches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "outreach_opportunity_id", null: false
    t.uuid "outreach_contact_id"
    t.string "touch_type", null: false
    t.text "notes", null: false
    t.datetime "touched_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "commitment_id"
    t.index ["commitment_id"], name: "index_employment_outreach_touches_on_commitment_id"
    t.index ["outreach_contact_id"], name: "index_employment_outreach_touches_on_outreach_contact_id"
    t.index ["outreach_opportunity_id"], name: "index_employment_outreach_touches_on_outreach_opportunity_id"
  end

  create_table "employment_stage_template_steps", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "stage_template_id", null: false
    t.integer "position", null: false
    t.string "stage_kind", null: false
    t.string "default_label", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stage_template_id", "position"], name: "index_stage_template_steps_on_template_and_position", unique: true
  end

  create_table "employment_stage_templates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.boolean "is_default", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["is_default"], name: "index_employment_stage_templates_on_is_default", unique: true, where: "(is_default = true)"
  end

  create_table "jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "ats_board_id", null: false
    t.string "external_id", null: false
    t.string "title", null: false
    t.string "status", default: "inbox", null: false
    t.integer "score"
    t.string "label"
    t.datetime "next_action_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "location"
    t.string "url"
    t.text "description"
    t.text "rationale"
    t.boolean "remote", default: false, null: false
    t.datetime "last_seen_at"
    t.index ["ats_board_id", "external_id"], name: "index_jobs_on_ats_board_id_and_external_id", unique: true
    t.index ["ats_board_id"], name: "index_jobs_on_ats_board_id"
  end

  create_table "lead_outreach_drafts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_lead_id", null: false
    t.string "channel", null: false
    t.string "subject"
    t.text "body"
    t.string "review_status", default: "pending_frontier", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_lead_id"], name: "index_lead_outreach_drafts_on_client_lead_id"
  end

  create_table "lead_touches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_lead_id", null: false
    t.string "touch_type", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_lead_id"], name: "index_lead_touches_on_client_lead_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "ats_assists", "jobs", on_delete: :nullify
  add_foreign_key "conference_connections", "conference_events"
  add_foreign_key "conference_touches", "conference_connections"
  add_foreign_key "employment_applications", "ats_assists", on_delete: :nullify
  add_foreign_key "employment_applications", "employment_documents", column: "cover_document_id", on_delete: :nullify
  add_foreign_key "employment_applications", "employment_documents", column: "resume_document_id", on_delete: :restrict
  add_foreign_key "employment_applications", "employment_outreach_opportunities", column: "outreach_opportunity_id"
  add_foreign_key "employment_applications", "jobs", on_delete: :nullify
  add_foreign_key "employment_commitments", "employment_outreach_contacts", column: "outreach_contact_id"
  add_foreign_key "employment_commitments", "employment_outreach_opportunities", column: "outreach_opportunity_id"
  add_foreign_key "employment_interview_processes", "employment_applications", column: "source_application_id"
  add_foreign_key "employment_interview_processes", "employment_outreach_opportunities", column: "source_lead_id"
  add_foreign_key "employment_interview_processes", "employment_stage_templates", column: "stage_template_id"
  add_foreign_key "employment_interview_processes", "jobs", column: "board_job_id"
  add_foreign_key "employment_interview_stages", "employment_interview_processes", column: "interview_process_id"
  add_foreign_key "employment_interview_stages", "employment_outreach_contacts", column: "interviewer_contact_id"
  add_foreign_key "employment_outreach_opportunities", "employment_outreach_contacts", column: "primary_contact_id"
  add_foreign_key "employment_outreach_reminders", "employment_commitments", column: "source_commitment_id"
  add_foreign_key "employment_outreach_reminders", "employment_outreach_opportunities", column: "outreach_opportunity_id"
  add_foreign_key "employment_outreach_touches", "employment_commitments", column: "commitment_id"
  add_foreign_key "employment_outreach_touches", "employment_outreach_contacts", column: "outreach_contact_id"
  add_foreign_key "employment_outreach_touches", "employment_outreach_opportunities", column: "outreach_opportunity_id"
  add_foreign_key "employment_stage_template_steps", "employment_stage_templates", column: "stage_template_id"
  add_foreign_key "jobs", "ats_boards"
  add_foreign_key "lead_outreach_drafts", "client_leads"
  add_foreign_key "lead_touches", "client_leads"
end
