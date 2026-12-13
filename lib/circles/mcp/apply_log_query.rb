# frozen_string_literal: true

require "base64"

module Circles
  module Mcp
    # Keyset paging for employment.apply_log_list (fixed sort: updated_at DESC, id DESC).
    module ApplyLogQuery
      LIST_MAX = 100

      module_function

      def page(scope, cursor:, limit:)
        scope = scope.order(updated_at: :desc, id: :desc)
        if cursor.present?
          data, err = decode_cursor(cursor)
          return [ nil, nil, err ] if err

          scope = scope.where("(updated_at, id) < (?, ?)", data[:v], data[:i])
        end
        lim = Support.clamp_limit(limit, max: LIST_MAX)
        rows = scope.limit(lim + 1).to_a
        nxt = nil
        if rows.size > lim
          last = rows[lim - 1]
          rows = rows.first(lim)
          nxt = encode_cursor(updated_at: last.updated_at, id: last.id)
        end
        [ rows, nxt, nil ]
      end

      def encode_cursor(updated_at:, id:)
        Base64.urlsafe_encode64(JSON.generate(v: updated_at.utc.iso8601(6), i: id), padding: false)
      end

      def decode_cursor(cursor)
        raw = cursor.to_s
        padded = raw + ("=" * ((4 - raw.length % 4) % 4))
        data = JSON.parse(Base64.urlsafe_decode64(padded), symbolize_names: true)
        return [ nil, Support.json_error("Invalid cursor") ] if data[:v].blank? || data[:i].blank?

        [ { v: Time.iso8601(data[:v].to_s), i: data[:i] }, nil ]
      rescue ArgumentError, JSON::ParserError
        [ nil, Support.json_error("Invalid cursor") ]
      end
    end
  end
end
