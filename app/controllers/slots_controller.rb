class SlotsController < ApplicationController
  allow_unauthenticated_access only: :show
  before_action :require_venue, only: %i[new create destroy]

  def show
    @slot = Slot.includes(:venue).find(params[:id])
    @my_booking = current_band && @slot.bookings.find_by(band: current_band)
  end

  def new
    @slot = current_venue.slots.new(date: Date.current + 7)
  end

  def create
    @slot = current_venue.slots.new(params.require(:slot).permit(:date, :fee_clp, :notes))
    if @slot.save
      redirect_to dashboard_path, notice: "Open date added for #{@slot.date.to_fs(:long)}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    slot = current_venue.slots.find(params[:id])
    if slot.accepted_booking
      redirect_to dashboard_path, alert: "This date has a confirmed show. Cancel the booking first."
    else
      slot.destroy
      redirect_to dashboard_path, notice: "Open date removed."
    end
  end
end
