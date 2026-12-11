# frozen_string_literal: true

class Employment::ApplicationsController < ApplicationController
  def create
    if params[:ats_assist_id].present?
      assist = Employment::AtsAssist.find(params[:ats_assist_id])
      result = Employment::MarkAssistApplied.new.call(
        assist,
        resume_variant: params[:resume_variant],
        cover_variant: params[:cover_variant].presence,
        resume_file: params[:resume_file],
        cover_file: params[:cover_file]
      )
      if result.ok?
        redirect_to employment_root_path, notice: "Marked applied: #{result.application.company_name} · #{result.application.role_title}"
      else
        @mark_applied_error = result.error
        @mark_applied_assist_id = assist.id
        render_employment_dashboard
      end
      return
    end

    result = Employment::CreateApplication.new.call(application_params)
    if result.ok?
      redirect_to employment_root_path, notice: "Logged #{result.application.company_name} · #{result.application.role_title}"
    else
      @application = result.application
      render_employment_dashboard
    end
  end

  def update
    app = Employment::Application.find(params[:id])
    result = Employment::UpdateApplication.new.call(app, application_params)
    if result.ok?
      redirect_to employment_root_path, notice: "Updated #{app.company_name}"
    else
      @application_update = app
      @application_update_error = result.error
      render_employment_dashboard
    end
  end

  private

  def application_params
    params.require(:application).permit(
      :company_name, :role_title, :jd_url, :ats_provider, :status, :source,
      :resume_variant, :cover_variant, :applied_on, :next_action, :location, :salary_note, :notes
    )
  end

  def render_employment_dashboard
    @inbox = Employment::StrongInbox.new.call
    @pipeline = Employment::Job.pipeline.includes(:ats_board).order(updated_at: :desc).limit(50)
    @applications = Employment::Application.includes(:resume_document, :cover_document)
      .order(Arel.sql("last_touched_at DESC NULLS LAST"), created_at: :desc).limit(50)
    @boards = Employment::AtsBoard.order(:name)
    @assists = Employment::AtsAssist.in_queue.order(created_at: :desc).limit(10)
    @assist_busy = Employment::AtsAssist.in_queue.pending_or_hydrating.exists?
    @profile = Employment::Profile.load
    render "employment/dashboards/show", status: :unprocessable_entity
  end
end
