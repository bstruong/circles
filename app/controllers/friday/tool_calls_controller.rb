class Friday::ToolCallsController < ApplicationController
  def create
    args = JSON.parse(params.fetch(:args_json, "{}"))
    result = Friday::ToolRegistry.new.call(
      params.require(:tool),
      args,
      confirmed: ActiveModel::Type::Boolean.new.cast(params[:confirmed])
    )
    redirect_back fallback_location: root_path, notice: "FRIDAY tool ok: #{params[:tool]} → #{result.class.name}##{result.try(:id)}"
  rescue Friday::ToolRegistry::NeedsConfirmation => e
    redirect_back fallback_location: root_path, alert: "Confirm required: #{e.message}. Re-submit with Confirm checked."
  rescue ArgumentError, ActiveRecord::RecordNotFound, JSON::ParserError => e
    redirect_back fallback_location: root_path, alert: "FRIDAY tool error: #{e.message}"
  end
end
