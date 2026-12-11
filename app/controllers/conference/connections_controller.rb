class Conference::ConnectionsController < ApplicationController
  def create
    connection = Conference::Connection.create!(connection_params)
    redirect_to conference_root_path, notice: "Added #{connection.name}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to conference_root_path, alert: e.record.errors.full_messages.to_sentence
  end

  private

  def connection_params
    params.require(:connection).permit(:conference_event_id, :name, :company, :profile_url, :cadence, :relationship_notes)
  end
end
