# frozen_string_literal: true

class Employment::OutreachInboundsController < ApplicationController
  def new
    @attrs = blank_attrs
    @errors = []
  end

  def create
    @attrs = blank_attrs.merge(inbound_params.to_h.symbolize_keys)
    @errors = []

    contact_result = Employment::CreateOutreachContact.new.call(
      full_name: @attrs[:full_name],
      email: @attrs[:email],
      contact_kind: @attrs[:contact_kind],
      company_name: @attrs[:contact_company]
    )
    unless contact_result.ok?
      @errors = contact_result.contact.errors.full_messages
      return render :new, status: :unprocessable_entity
    end

    opp_result = Employment::CreateOutreachOpportunity.new.call(
      company_name: @attrs[:company_name],
      role_title: @attrs[:role_title],
      stage: @attrs[:stage],
      source: "manual",
      primary_contact_id: contact_result.contact.id,
      location: @attrs[:location].presence
    )
    unless opp_result.ok?
      @errors = opp_result.opportunity.errors.full_messages
      return render :new, status: :unprocessable_entity
    end

    redirect_to employment_outreach_path,
      notice: "Logged #{opp_result.opportunity.company_name} · #{opp_result.opportunity.role_title}"
  end

  private

  def blank_attrs
    { full_name: "", email: "", contact_kind: "", contact_company: "",
      company_name: "", role_title: "", stage: "inbound_new", location: "" }
  end

  def inbound_params
    params.fetch(:inbound, {}).permit(*blank_attrs.keys)
  end
end
