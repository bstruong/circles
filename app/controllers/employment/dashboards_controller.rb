class Employment::DashboardsController < ApplicationController
  def show
    @inbox = Employment::StrongInbox.new.call
    @pipeline = Employment::Job.pipeline.includes(:ats_board).order(updated_at: :desc).limit(50)
    @applications = Employment::Application.includes(:resume_document, :cover_document)
      .order(Arel.sql("last_touched_at DESC NULLS LAST"), created_at: :desc).limit(50)
    @boards = Employment::AtsBoard.order(:name)
    @assists = Employment::AtsAssist.in_queue.order(created_at: :desc).limit(10)
    @assist_busy = Employment::AtsAssist.in_queue.pending_or_hydrating.exists?
    @profile = Employment::Profile.load
  end
end
