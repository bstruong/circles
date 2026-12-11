# frozen_string_literal: true

module Friday
  # Namespaced tools wrapping track services. Writes require confirmed: true.
  class ToolRegistry
    NeedsConfirmation = Class.new(StandardError)

    def initialize(tools: self.class.default_tools)
      @tools = tools.index_by(&:name)
    end

    def self.default_tools
      [
        Tools::ConferenceLogTouch.new,
        Tools::EmploymentPipelineUpdate.new,
        Tools::ClientsStageChange.new,
        Tools::ClientsApproveDraft.new
      ]
    end

    def names = @tools.keys

    def call(name, args, confirmed: false)
      tool = @tools.fetch(name.to_s) { raise ArgumentError, "unknown tool: #{name}" }
      kwargs = args.to_h.symbolize_keys
      raise NeedsConfirmation, tool.summary(**kwargs) if tool.write? && !confirmed

      tool.call(**kwargs)
    end
  end
end
