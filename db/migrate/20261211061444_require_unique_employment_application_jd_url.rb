# frozen_string_literal: true

class RequireUniqueEmploymentApplicationJdUrl < ActiveRecord::Migration[8.1]
  INDEX = "index_employment_applications_on_jd_url"

  def up
    nulls = select_value("SELECT COUNT(*) FROM employment_applications WHERE jd_url IS NULL").to_i
    blanks = select_value("SELECT COUNT(*) FROM employment_applications WHERE jd_url IS NOT NULL AND btrim(jd_url) = ''").to_i
    dupes = select_value("SELECT COUNT(*) FROM (SELECT 1 FROM employment_applications WHERE jd_url IS NOT NULL AND btrim(jd_url) <> '' GROUP BY jd_url HAVING COUNT(*) > 1) t").to_i
    raise "jd_url dirty null=#{nulls} blank=#{blanks} dupes=#{dupes}" if nulls + blanks + dupes > 0

    remove_index :employment_applications, name: INDEX
    change_column_null :employment_applications, :jd_url, false
    add_index :employment_applications, :jd_url, unique: true, name: INDEX
  end

  def down
    remove_index :employment_applications, name: INDEX
    change_column_null :employment_applications, :jd_url, true
    add_index :employment_applications, :jd_url, unique: true,
      where: "jd_url IS NOT NULL", name: INDEX
  end
end
