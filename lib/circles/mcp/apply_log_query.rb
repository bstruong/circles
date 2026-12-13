# frozen_string_literal: true

require "base64"

module Circles
  module Mcp
    # Filter + keyset paging for employment.apply_log_list.
    module ApplyLogQuery
      LIST_MAX = 100
      SORTS = %w[updated_at created_at company_name].freeze
      PACIFIC = "America/Los_Angeles"
      KEYSET = {
        [ "updated_at", "desc" ] => [ "(updated_at, id) < (?, ?)", { updated_at: :desc, id: :desc } ],
        [ "updated_at", "asc" ] => [ "(updated_at, id) > (?, ?)", { updated_at: :asc, id: :asc } ],
        [ "created_at", "desc" ] => [ "(created_at, id) < (?, ?)", { created_at: :desc, id: :desc } ],
        [ "created_at", "asc" ] => [ "(created_at, id) > (?, ?)", { created_at: :asc, id: :asc } ],
        [ "company_name", "desc" ] => [ "(company_name, id) < (?, ?)", { company_name: :desc, id: :desc } ],
        [ "company_name", "asc" ] => [ "(company_name, id) > (?, ?)", { company_name: :asc, id: :asc } ]
      }.freeze

      module_function

      def filtered_scope(args)
        scope = Employment::Application.all
        scope = scope.where(status: args[:status]) if args[:status].present?
        scope = scope.where(source: args[:source]) if args[:source].present?
        scope = scope.where(ats_provider: args[:ats_provider]) if args[:ats_provider].present?
        scope = scope.where(jd_url: args[:jd_url]) if args[:jd_url].present?
        if args[:resume_variant].present?
          scope = scope.joins(:resume_document)
            .where(employment_documents: { catalog_key: args[:resume_variant] })
        end
        scope = Support.like_q(scope, args[:q], "company_name", "role_title")
        apply_date_filters(scope, args)
      end

      def apply_date_filters(scope, args)
        if args[:applied_after].present?
          day, err = parse_date_only(args[:applied_after], :applied_after)
          return [ scope, err ] if err
          scope = scope.where(applied_on: day..)
        end
        if args[:applied_before].present?
          day, err = parse_date_only(args[:applied_before], :applied_before)
          return [ scope, err ] if err
          scope = scope.where(applied_on: ..day)
        end
        if args[:created_after].present?
          ts, err = parse_created_bound(args[:created_after], :created_after, :beginning)
          return [ scope, err ] if err
          scope = scope.where(created_at: ts..)
        end
        if args[:created_before].present?
          ts, err = parse_created_bound(args[:created_before], :created_before, :end)
          return [ scope, err ] if err
          scope = scope.where(created_at: ..ts)
        end
        [ scope, nil ]
      end

      def parse_date_only(value, field)
        [ Date.iso8601(value.to_s.strip), nil ]
      rescue ArgumentError
        [ nil, Support.json_error("Invalid #{field}: expected YYYY-MM-DD") ]
      end

      def parse_created_bound(value, field, edge)
        s = value.to_s.strip
        zone = ActiveSupport::TimeZone[PACIFIC]
        if s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
          day = Date.iso8601(s)
          local = zone.local(day.year, day.month, day.day)
          [ edge == :beginning ? local.beginning_of_day : local.end_of_day, nil ]
        else
          [ Time.iso8601(s), nil ]
        end
      rescue ArgumentError
        [ nil, Support.json_error("Invalid #{field}: expected YYYY-MM-DD or ISO-8601 datetime") ]
      end

      def normalize_sort(sort_by, sort_dir)
        by = sort_by.presence || "updated_at"
        dir = sort_dir.presence || "desc"
        return [ nil, nil, Support.json_error("Invalid sort_by: #{by}") ] unless SORTS.include?(by)
        return [ nil, nil, Support.json_error("Invalid sort_dir: #{dir}") ] unless %w[asc desc].include?(dir)
        [ by, dir, nil ]
      end

      def page(scope, cursor:, sort_by:, sort_dir:, limit:)
        clause, order_hash = KEYSET.fetch([ sort_by, sort_dir ])
        scope = scope.order(order_hash)
        if cursor.present?
          data, err = decode_cursor(cursor, sort_by: sort_by, sort_dir: sort_dir)
          return [ nil, nil, err ] if err
          scope = scope.where(clause, data[:v], data[:i])
        end
        lim = Support.clamp_limit(limit, max: LIST_MAX)
        rows = scope.limit(lim + 1).to_a
        nxt = nil
        if rows.size > lim
          last = rows[lim - 1]
          rows = rows.first(lim)
          nxt = encode_cursor(sort_by:, sort_dir:, sort_value: cursor_value(last, sort_by), id: last.id)
        end
        [ rows, nxt, nil ]
      end

      def cursor_value(row, sort_by)
        case sort_by
        when "company_name" then row.company_name
        else row.public_send(sort_by).utc.iso8601(6)
        end
      end

      def summarize(scope, group_by_day_field:)
        field = group_by_day_field.presence || "applied_on"
        return [ nil, Support.json_error("Invalid group_by_day_field: #{field}") ] unless %w[applied_on created_at].include?(field)

        by_day_raw = if field == "created_at"
          scope.group(Arel.sql("((created_at AT TIME ZONE 'UTC') AT TIME ZONE 'America/Los_Angeles')::date")).count
        else
          scope.group(:applied_on).count
        end
        by_day = by_day_raw.map { |day, count| { "day" => day&.to_s, "count" => count } }
          .sort_by { |row| row["day"] || "" }
        [
          {
            total: scope.count,
            by_status: scope.group(:status).count,
            by_day: by_day,
            by_source: scope.group(Arel.sql("COALESCE(source, '')")).count,
            by_ats_provider: scope.group(Arel.sql("COALESCE(ats_provider, '')")).count,
            group_by_day_field: field
          },
          nil
        ]
      end

      def encode_cursor(sort_by:, sort_dir:, sort_value:, id:)
        Base64.urlsafe_encode64(JSON.generate(s: sort_by, d: sort_dir, v: sort_value, i: id), padding: false)
      end

      def decode_cursor(cursor, sort_by:, sort_dir:)
        raw = cursor.to_s
        padded = raw + ("=" * ((4 - raw.length % 4) % 4))
        data = JSON.parse(Base64.urlsafe_decode64(padded), symbolize_names: true)
        s = data[:s] || "updated_at"
        d = data[:d] || "desc"
        return [ nil, Support.json_error("Invalid cursor for current sort") ] if s != sort_by || d != sort_dir || data[:v].nil? || data[:i].blank?
        v = sort_by == "company_name" ? data[:v].to_s : Time.iso8601(data[:v].to_s)
        [ { v: v, i: data[:i] }, nil ]
      rescue ArgumentError, JSON::ParserError
        [ nil, Support.json_error("Invalid cursor") ]
      end
    end
  end
end
