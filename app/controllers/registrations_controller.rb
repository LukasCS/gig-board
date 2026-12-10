# Sign up as a band or as a venue. The account and its profile are created together.
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_url, alert: "Try again later." }

  def new
    @kind = params[:kind] == "venue" ? "venue" : "band"
    @user = User.new
    @profile = @kind == "venue" ? Venue.new : Band.new
  end

  def create
    @kind = params[:kind] == "venue" ? "venue" : "band"
    @user = User.new(params.require(:user).permit(:email_address, :password, :password_confirmation))
    @profile = @kind == "venue" ? Venue.new(venue_params) : Band.new(band_params)
    @profile.user = @user

    saved = ActiveRecord::Base.transaction do
      @user.save && @profile.save || raise(ActiveRecord::Rollback)
    end

    if saved
      start_new_session_for @user
      redirect_to dashboard_path, notice: "Welcome to Gig Board, #{@profile.name}."
    else
      @user.errors.merge!(@profile.errors)
      render :new, status: :unprocessable_entity
    end
  end

  private

  def band_params
    params.fetch(:band, {}).permit(:name, :city, :genre, :members, :bio)
  end

  def venue_params
    params.fetch(:venue, {}).permit(:name, :city, :capacity, :bio)
  end
end
