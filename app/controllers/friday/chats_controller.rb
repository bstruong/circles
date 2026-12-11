class Friday::ChatsController < ApplicationController
  def create
    content = Friday::Client.new.chat([
      { role: "system", content: "You are FRIDAY for Circles. Suggest only; never claim to have sent or applied." },
      { role: "user", content: params.require(:message) }
    ])
    redirect_back fallback_location: root_path, notice: "FRIDAY: #{content.truncate(280)}"
  rescue Friday::Client::Error => e
    redirect_back fallback_location: root_path, alert: e.message
  end
end
