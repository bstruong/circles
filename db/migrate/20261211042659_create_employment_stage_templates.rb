class CreateEmploymentStageTemplates < ActiveRecord::Migration[8.1]
  def change
    create_table :employment_stage_templates, id: :uuid do |t|
      t.string :name, null: false
      t.boolean :is_default, null: false, default: false
      t.timestamps
    end
    add_index :employment_stage_templates, :is_default, unique: true,
      where: "(is_default = true)"

    create_table :employment_stage_template_steps, id: :uuid do |t|
      t.references :stage_template, null: false, type: :uuid, index: false,
        foreign_key: { to_table: :employment_stage_templates }
      t.integer :position, null: false
      t.string :stage_kind, null: false
      t.string :default_label, null: false
      t.timestamps
    end
    add_index :employment_stage_template_steps, %i[stage_template_id position],
      unique: true, name: "index_stage_template_steps_on_template_and_position"
  end
end
