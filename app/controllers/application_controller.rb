# frozen_string_literal: true

class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  # Auth gate lives here (not Devise route constraints) so development /
  # workstation Compose can bypass without weakening test or real production.
  before_action :authenticate_or_bypass_for_development!

  private

  def authenticate_or_bypass_for_development!
    return if devise_controller?

    if dev_auth_bypass?
      auto_sign_in_dev_owner
      return
    end

    authenticate_user!
  end

  def dev_auth_bypass?
    return true if Rails.env.development?

    bypass = ActiveModel::Type::Boolean.new.cast(ENV.fetch("CIRCLES_DEV_AUTH_BYPASS", "false"))
    return false unless bypass

    # Compose runs RAILS_ENV=production on the workstation. Require an explicit
    # workstation flag so a copied compose/prod deploy cannot silently skip Devise.
    return true unless Rails.env.production?

    ActiveModel::Type::Boolean.new.cast(ENV.fetch("CIRCLES_WORKSTATION", "false"))
  end

  def auto_sign_in_dev_owner
    return if user_signed_in?

    email = ENV.fetch("CIRCLES_SEED_EMAIL", "owner@circles.local")
    sign_in(User.find_by!(email: email))
  end

  def after_sign_in_path_for(_resource)
    root_path
  end

  def after_sign_out_path_for(_resource_or_scope)
    new_user_session_path
  end
end
