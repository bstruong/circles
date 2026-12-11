# frozen_string_literal: true

module Employment
  class CompleteCommitment
    Result = Data.define(:ok?, :commitment, :error)
    OUTCOMES = { "fulfilled" => "done", "broken" => "broken" }.freeze

    def call(commitment, outcome:)
      status = OUTCOMES[outcome.to_s]
      return Result.new(ok?: false, commitment: commitment, error: "outcome is invalid") if status.nil?
      unless commitment.status == "open"
        return Result.new(ok?: false, commitment: commitment, error: "commitment must be open")
      end

      commitment.update!(status: status)
      Result.new(ok?: true, commitment: commitment, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(ok?: false, commitment: e.record, error: e.record.errors.full_messages.to_sentence)
    end
  end
end
