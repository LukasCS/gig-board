class DashboardsController < ApplicationController
  def show
    if (@band = current_band)
      bookings = @band.bookings.includes(slot: :venue).order(:date)
      @to_answer = bookings.pending.where(initiated_by: "venue")
      @waiting = bookings.pending.where(initiated_by: "band")
      @confirmed = bookings.accepted.where(date: Date.current..)
      @closed = bookings.where(status: %w[declined cancelled]).order(updated_at: :desc).limit(20)
      render :band
    elsif (@venue = current_venue)
      bookings = Booking.joins(:slot).where(slots: { venue_id: @venue.id }).includes(:band, slot: :venue).order(:date)
      @to_answer = bookings.pending.where(initiated_by: "band")
      @waiting = bookings.pending.where(initiated_by: "venue")
      @confirmed = bookings.accepted.where(date: Date.current..)
      @closed = bookings.where(status: %w[declined cancelled]).reorder(updated_at: :desc).limit(20)
      @open_slots = @venue.open_slots
      render :venue
    else
      redirect_to root_path
    end
  end
end
