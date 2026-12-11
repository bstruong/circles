class CreateEmploymentInterviewProcesses < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_interview_processes, id: :uuid do |t|
      t.string :company_name, null: false
      t.string :role_title, null: false
      t.string :status, null: false, default: "active"
      t.references :source_lead, null: true, type: :uuid,
        foreign_key: { to_table: :employment_outreach_opportunities }
      t.references :source_application, null: true, type: :uuid,
        foreign_key: { to_table: :employment_applications }
      t.text :origin_rationale
      t.references :stage_template, null: true, type: :uuid,
        foreign_key: { to_table: :employment_stage_templates }
      t.references :board_job, null: true, type: :uuid,
        foreign_key: { to_table: :jobs }
      t.datetime :converted_at
      t.timestamps
    end
    add_check_constraint :employment_interview_processes,
      "(source_lead_id IS NOT NULL AND source_application_id IS NULL) OR " \
      "(source_lead_id IS NULL AND source_application_id IS NOT NULL)",
      name: "interview_processes_source_xor"

    create_table :employment_interview_stages, id: :uuid do |t|
      t.references :interview_process, null: false, type: :uuid, index: false,
        foreign_key: { to_table: :employment_interview_processes }
      t.integer :position, null: false
      t.string :stage_kind, null: false
      t.string :label, null: false
      t.string :status, null: false, default: "planned"
      t.datetime :scheduled_at
      t.string :outcome
      t.text :notes
      t.references :interviewer_contact, null: true, type: :uuid,
        foreign_key: { to_table: :employment_outreach_contacts }
      t.timestamps
    end
    add_index :employment_interview_stages, %i[interview_process_id position],
      unique: true, name: "index_interview_stages_on_process_and_position"
  end
end
