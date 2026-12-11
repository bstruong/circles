# frozen_string_literal: true

class Employment::OutreachContactsController < ApplicationController
  def show
    @contact = Employment::OutreachContact.find(params[:id])
    @opportunities = Employment::OutreachOpportunity
      .where(primary_contact_id: @contact.id)
      .order(last_touched_at: :desc)
  end
end
