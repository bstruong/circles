# frozen_string_literal: true

class Employment::OutreachOpportunitiesController < ApplicationController
  def show
    @opportunity = Employment::OutreachOpportunity.includes(:primary_contact, :touches, :reminders)
      .find(params[:id])
    @contact = @opportunity.primary_contact
    @reminders = @opportunity.reminders.order(due_at: :asc)
    @touches = @opportunity.touches.order(touched_at: :desc).limit(20)
  end
end
