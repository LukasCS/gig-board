class Slot < ApplicationRecord
  belongs_to :venue
  has_many :bookings, dependent: :destroy

  validates :date, presence: true, uniqueness: { scope: :venue_id, message: "already has a slot at this venue" }
  validates :fee_clp, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :notes, length: { maximum: 200 }
  validate :date_not_in_past, on: :create

  scope :upcoming, -> { where(date: Date.current..) }
  scope :open, -> { where.not(id: Booking.accepted.select(:slot_id)) }
  scope :in_city, ->(city) { city.present? ? joins(:venue).where(venues: { city: city }) : all }
  scope :between, lambda { |from, to|
    scope = all
    scope = scope.where(date: from..) if from.present?
    scope = scope.where(date: ..to) if to.present?
    scope
  }

  def accepted_booking
    bookings.accepted.first
  end

  def open?
    accepted_booking.nil?
  end

  private

  def date_not_in_past
    errors.add(:date, "can't be in the past") if date.present? && date < Date.current
  end
end
