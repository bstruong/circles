class Conference::DashboardsController < ApplicationController
  def show
    @due = Conference::DueThisWeek.new.call
    @events = Conference::Event.order(starts_on: :desc).limit(20)
    @connections = Conference::Connection.includes(:event).order(updated_at: :desc).limit(30)
  end
end
