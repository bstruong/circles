class Clients::DashboardsController < ApplicationController
  def show
    @leads = Clients::Lead.order(updated_at: :desc).limit(50)
    @drafts = Clients::OutreachDraft.includes(:lead).where(review_status: "pending_frontier").order(created_at: :desc)
  end
end
