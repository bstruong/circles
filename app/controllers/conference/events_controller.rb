class Conference::EventsController < ApplicationController
  def create
    event = Conference::Event.create!(event_params)
    redirect_to conference_root_path, notice: "Added event #{event.name}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to conference_root_path, alert: e.record.errors.full_messages.to_sentence
  end

  private

  def event_params
    params.require(:event).permit(:name, :starts_on, :location)
  end
end
