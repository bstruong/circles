class Clients::DraftsController < ApplicationController
  def create
    lead = Clients::Lead.find(params[:lead_id])
    Clients::DraftOutreach.new.call(
      lead,
      channel: params.require(:draft).fetch(:channel),
      subject: params.dig(:draft, :subject),
      body: params.require(:draft).fetch(:body)
    )
    redirect_to clients_root_path, notice: "Draft created (pending review)"
  end

  def update
    draft = Clients::OutreachDraft.find(params[:id])
    Clients::ApproveDraft.new.call(draft, status: params.require(:draft).fetch(:review_status))
    redirect_to clients_root_path, notice: "Draft marked #{draft.review_status}"
  end
end
