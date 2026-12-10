# Open dates across northern Chile, filterable by city and date range.
class HomeController < ApplicationController
  allow_unauthenticated_access

  def index
    @city = params[:city].presence
    @from = parse_date(params[:from]) || Date.current
    @to = parse_date(params[:to])
    @slots = Slot.open.upcoming.in_city(@city).between(@from, @to)
                 .includes(:venue).order(:date, :id).limit(100)
  end

  private

  def parse_date(value)
    Date.iso8601(value) if value.present?
  rescue Date::Error
    nil
  end
end
