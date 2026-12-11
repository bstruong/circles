# frozen_string_literal: true

class Employment::AtsAssistsController < ApplicationController
  def create
    result = Employment::RunAtsExtract.new.call(raw_url: params.require(:ats_assist).fetch(:source_url))
    notice_or_alert(result)
  end

  def extract
    result = Employment::RunAtsExtract.new.call(assist: Employment::AtsAssist.find(params[:id]))
    notice_or_alert(result)
  end

  private

  def notice_or_alert(result)
    if result.ok?
      redirect_to employment_root_path,
        notice: "Extract started — card updates when JD, questions, and Gemini prompt are ready."
    else
      redirect_to employment_root_path, alert: result.error
    end
  end
end
