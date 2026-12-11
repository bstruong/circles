# frozen_string_literal: true

class ChangeEmploymentApplicationDocumentColumns < ActiveRecord::Migration[8.1]
  def up
    missing = execute("SELECT COUNT(*) FROM employment_applications WHERE resume_document_id IS NULL").first["count"].to_i
    raise "cannot NOT NULL resume_document_id: #{missing} apps missing FK" if missing.positive?

    change_column_null :employment_applications, :resume_document_id, false
    remove_column :employment_applications, :resume_variant, :string
    remove_column :employment_applications, :cover_variant, :string

    say_with_time "purge per-application resume/cover attachments" do
      ActiveStorage::Attachment.where(
        record_type: "Employment::Application",
        name: %w[resume_file cover_file]
      ).find_each(&:purge)
    end
  end

  def down
    add_column :employment_applications, :resume_variant, :string
    add_column :employment_applications, :cover_variant, :string
    change_column_null :employment_applications, :resume_document_id, true
  end
end
