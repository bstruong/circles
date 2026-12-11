class Clients::LeadsController < ApplicationController
  def create
    lead = Clients::Lead.create!(lead_params)
    redirect_to clients_root_path, notice: "Added lead #{lead.name}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to clients_root_path, alert: e.record.errors.full_messages.to_sentence
  end

  def update
    lead = Clients::Lead.find(params[:id])
    Clients::StageChange.new.call(lead, stage: params.require(:lead).fetch(:stage))
    redirect_to clients_root_path, notice: "Updated stage for #{lead.name}"
  end

  private

  def lead_params
    params.require(:lead).permit(:name, :company, :source, :stage, :need_notes)
  end
end
