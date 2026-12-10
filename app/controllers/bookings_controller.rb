# Bands request open dates; venues invite bands to open dates.
# Only the other side can accept or decline; either side can cancel.
class BookingsController < ApplicationController
  before_action :set_booking, only: %i[accept decline cancel]

  def create
    if current_band
      slot = Slot.find(params.require(:slot_id))
      booking = Booking.new(slot: slot, band: current_band, initiated_by: "band", message: params[:message])
    elsif current_venue
      slot = current_venue.slots.find(params.require(:slot_id))
      band = Band.find(params.require(:band_id))
      booking = Booking.new(slot: slot, band: band, initiated_by: "venue", message: params[:message])
    else
      return redirect_to root_path, alert: "Sign in as a band or a venue first."
    end

    if booking.save
      redirect_to dashboard_path, notice: booking.initiated_by == "band" ? "Request sent to #{slot.venue.name}." : "Invitation sent to #{booking.band.name}."
    else
      redirect_back fallback_location: root_path, alert: booking.errors.full_messages.to_sentence
    end
  end

  def accept
    return forbidden unless responder?
    @booking.accept!
    redirect_to dashboard_path, notice: "Confirmed: #{@booking.band.name} at #{@booking.venue.name} on #{@booking.date.to_fs(:long)}."
  rescue Booking::Conflict => e
    redirect_to dashboard_path, alert: e.message
  end

  def decline
    return forbidden unless responder?
    @booking.decline!
    redirect_to dashboard_path, notice: "Declined."
  rescue Booking::Conflict => e
    redirect_to dashboard_path, alert: e.message
  end

  def cancel
    return forbidden unless party?
    @booking.cancel!
    redirect_to dashboard_path, notice: "Cancelled."
  rescue Booking::Conflict => e
    redirect_to dashboard_path, alert: e.message
  end

  private

  def set_booking
    @booking = Booking.includes(slot: :venue).find(params[:id])
  end

  def my_side
    if current_band && @booking.band_id == current_band.id
      "band"
    elsif current_venue && @booking.venue.id == current_venue.id
      "venue"
    end
  end

  def party?
    my_side.present?
  end

  def responder?
    my_side == @booking.responder_side
  end

  def forbidden
    redirect_to dashboard_path, alert: "You can't change that booking."
  end
end
