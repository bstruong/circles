# frozen_string_literal: true

module Employment
  class Discover
    Result = Data.define(:board, :ok?, :upserted, :error)

    def initialize(boards: nil, triage: true)
      @boards = boards
      @triage = triage
    end

    def call
      list = @boards || AtsBoard.where(enabled: true)
      list.map { |board| poll(board) }
    end

    def poll(board)
      fetched = Adapters.for(board).fetch
      unless fetched[:ok]
        return Result.new(board: board, ok?: false, upserted: 0, error: fetched[:error])
      end

      upserted = 0
      fetched[:jobs].each do |normalized|
        upsert(board, normalized)
        upserted += 1
      end
      RulesTriage.new.triage_unscored!(board.jobs.unscored) if @triage
      Result.new(board: board, ok?: true, upserted: upserted, error: nil)
    end

    private

    def upsert(board, normalized)
      job = board.jobs.find_or_initialize_by(external_id: normalized.external_id)
      job.assign_attributes(
        title: normalized.title,
        location: normalized.location,
        remote: normalized.remote,
        url: normalized.url,
        description: normalized.description,
        last_seen_at: Time.current,
        status: job.status.presence || "inbox"
      )
      if job.persisted? && (job.title_changed? || job.description_changed?)
        job.score = nil
        job.label = nil
        job.rationale = nil
      end
      job.save!
      job
    end
  end
end
