# frozen_string_literal: true

module Employment
  NormalizedJob = Data.define(:external_id, :title, :location, :remote, :url, :description)
end
