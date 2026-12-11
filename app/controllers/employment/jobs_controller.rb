class Employment::JobsController < ApplicationController
  def update
    job = Employment::Job.find(params[:id])
    Employment::PipelineUpdate.new.call(job, status: params.require(:job).fetch(:status))
    redirect_to employment_root_path, notice: "Updated #{job.title}"
  end
end
