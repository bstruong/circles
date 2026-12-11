# frozen_string_literal: true

module Employment
  module Resumes
    CATALOG = Rails.root.join("config/employment_resumes.yml")
    DIR = Rails.root.join("config/resumes")

    module_function

    def variants
      YAML.safe_load_file(CATALOG, permitted_classes: [ Symbol ], aliases: true)&.fetch("variants", {}) || {}
    end

    def options_for_select
      variants.map { |key, meta| [ meta["label"].presence || key, key ] }
    end

    # Catalog key for Mark applied / Log defaults. Maps role title → resume variant.
    # Unknown titles (e.g. Intern) → nil so Mark applied requires an explicit choice/upload.
    def suggest_for(role_title)
      case AtsPromptPackage.explicit_lens(role_title)
      when "fde" then "fde"
      when "swe", "product", "applied_ai" then "swe"
      end
    end


    def path_for(key)
      file = variants.dig(key.to_s, "file")
      return nil if file.blank?

      DIR.join(file)
    end
  end
end
