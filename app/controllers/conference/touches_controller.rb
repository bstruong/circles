class Conference::TouchesController < ApplicationController
  def create
    connection = Conference::Connection.find(params[:connection_id])
    Conference::LogTouch.new.call(
      connection,
      touch_type: params.require(:touch).fetch(:touch_type),
      notes: params.dig(:touch, :notes)
    )
    redirect_to conference_root_path, notice: "Logged touch for #{connection.name}"
  end
end
