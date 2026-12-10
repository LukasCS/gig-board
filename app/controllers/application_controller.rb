class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  helper_method :current_user, :current_band, :current_venue

  private

  def current_user
    authenticated? && Current.user
  end

  def current_band
    current_user && current_user.band
  end

  def current_venue
    current_user && current_user.venue
  end

  def require_band
    redirect_to root_path, alert: "Only band accounts can do that." unless current_band
  end

  def require_venue
    redirect_to root_path, alert: "Only venue accounts can do that." unless current_venue
  end
end
