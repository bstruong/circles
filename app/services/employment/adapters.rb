# frozen_string_literal: true

module Employment
  module Adapters
    REGISTRY = {
      "greenhouse" => "Employment::Adapters::Greenhouse",
      "manual" => "Employment::Adapters::Manual"
    }.freeze

    module_function

    def for(board)
      klass_name = REGISTRY[board.ats]
      raise ArgumentError, "No adapter for ats=#{board.ats}" unless klass_name

      klass_name.constantize.new(board_token: board.board_token)
    end
  end
end
