# frozen_string_literal: true

module Employment
  module Adapters
    # No network. Used for operator-seeded boards; discover is a no-op upsert path.
    class Manual
      def initialize(board_token: nil, **)
        @board_token = board_token
      end

      def fetch
        { ok: true, jobs: [], error: nil }
      end
    end
  end
end
