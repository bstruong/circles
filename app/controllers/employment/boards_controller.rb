class Employment::BoardsController < ApplicationController
  def create
    board = Employment::AtsBoard.create!(board_params)
    redirect_to employment_root_path, notice: "Added board #{board.name}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to employment_root_path, alert: e.record.errors.full_messages.to_sentence
  end

  private

  def board_params
    params.require(:ats_board).permit(:name, :ats, :board_token, :enabled)
  end
end
