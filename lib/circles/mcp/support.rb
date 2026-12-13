# frozen_string_literal: true

module Circles
  module Mcp
    module Support
      DEFAULT_LIMIT = 25
      MAX_LIMIT = 50

      module_function

      def clamp_limit(limit, max: MAX_LIMIT)
        n = Integer(limit, exception: false) || DEFAULT_LIMIT
        n = DEFAULT_LIMIT if n <= 0
        [ n, max ].min
      end

      def json_ok(payload)
        MCP::Tool::Response.new([ { type: "text", text: JSON.generate(payload) } ])
      end

      def json_error(message)
        MCP::Tool::Response.new([ { type: "text", text: message } ], error: true)
      end

      def find_or_error(model, id)
        record = model.find_by(id: id)
        return [ nil, json_error("#{model.name} not found") ] if record.nil?

        [ record, nil ]
      end

      def like_q(scope, q, *columns)
        return scope if q.blank?

        pattern = "%#{ActiveRecord::Base.sanitize_sql_like(q.to_s.strip)}%"
        clause = columns.map { |c| "#{c} ILIKE ?" }.join(" OR ")
        scope.where(clause, *Array.new(columns.size, pattern))
      end

      def truncate_text(value, limit: 200)
        return nil if value.nil?

        text = value.to_s
        return text if text.length <= limit

        "#{text[0, limit]}…"
      end

      def string_enum(values, description: nil)
        schema = { type: "string", enum: values.to_a }
        schema[:description] = description if description
        schema
      end

      def resolve_opportunity_id(id:, opportunity_id:)
        opportunity_id.presence || id.presence
      end

      def find_opportunity_or_error(id:, opportunity_id:)
        resolved = resolve_opportunity_id(id: id, opportunity_id: opportunity_id)
        return [ nil, json_error("Both 'id' and 'opportunity_id' are blank — provide at least one.") ] if resolved.nil?

        find_or_error(Employment::OutreachOpportunity, resolved)
      end

      def suggest_employment_tool(name)
        return nil if name.to_s.strip.empty?

        names = Circles::Mcp.tools.map(&:name_value)
        return nil if names.include?(name)
        return nil if name.include?(".")

        candidate = "employment.#{name}"
        names.include?(candidate) ? candidate : nil
      end

      # Returns an isError Tool::Response when +args+ contains keys outside +allowed+;
      # otherwise nil. Prevents Ruby unknown-keyword ArgumentError → MCP Internal error.
      def reject_unknown_args(args, allowed)
        allowed_syms = allowed.map(&:to_sym)
        unknown = (args.keys.map(&:to_sym) - allowed_syms).uniq.sort
        return nil if unknown.empty?

        json_error(
          "Unknown argument(s): #{unknown.join(', ')}. " \
          "Supported: #{allowed_syms.map(&:to_s).sort.join(', ')}"
        )
      end
    end
  end
end
