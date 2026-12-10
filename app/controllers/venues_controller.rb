class VenuesController < ApplicationController
  allow_unauthenticated_access only: %i[index show]
  before_action :require_venue, only: %i[edit update]

  def index
    @city = params[:city].presence
    @venues = Venue.in_city(@city).order(:name).limit(200)
  end

  def show
    @venue = Venue.find(params[:id])
    @open_slots = @venue.open_slots
    @gigs = Booking.accepted.joins(:slot).where(slots: { venue_id: @venue.id }).where(date: Date.current..)
                   .includes(:band, :slot).order(:date)
  end

  def edit
    @venue = current_venue
  end

  def update
    @venue = current_venue
    if @venue.update(params.require(:venue).permit(:name, :city, :capacity, :bio))
      redirect_to @venue, notice: "Profile updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end
end
