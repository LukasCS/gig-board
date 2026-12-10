class BandsController < ApplicationController
  allow_unauthenticated_access only: %i[index show]
  before_action :require_band, only: %i[edit update]

  def index
    @city = params[:city].presence
    @genre = params[:genre].presence
    @bands = Band.in_city(@city).of_genre(@genre).order(:name).limit(200)
  end

  def show
    @band = Band.find(params[:id])
    @gigs = @band.confirmed_gigs.where(date: Date.current..)
    @invitable_slots = current_venue ? current_venue.open_slots.where.not(id: @band.bookings.select(:slot_id)) : Slot.none
  end

  def edit
    @band = current_band
  end

  def update
    @band = current_band
    if @band.update(params.require(:band).permit(:name, :city, :genre, :members, :bio))
      redirect_to @band, notice: "Profile updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end
end
