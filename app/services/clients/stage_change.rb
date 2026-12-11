# frozen_string_literal: true

module Clients
  # Sole writer for Clients::Lead#stage.
  class StageChange
    def call(lead, stage:)
      raise ArgumentError, "invalid stage" unless Lead::STAGES.include?(stage)

      lead.update!(stage: stage)
      lead
    end
  end
end
