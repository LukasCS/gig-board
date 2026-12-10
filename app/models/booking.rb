# A band asking a venue for a slot (initiated_by "band"), or a venue inviting
# a band to a slot (initiated_by "venue"). The other side accepts or declines.
class Booking < ApplicationRecord
  STATUSES = %w[pending accepted declined cancelled].freeze
  SIDES = %w[band venue].freeze

  class Conflict < StandardError; end

  belongs_to :slot
  belongs_to :band

  enum :status, STATUSES.index_by(&:itself), validate: true
  validates :initiated_by, inclusion: { in: SIDES }
  validates :band_id, uniqueness: { scope: :slot_id, message: "already has a request for this date" }
  validates :message, length: { maximum: 1000 }
  validate :slot_is_open, on: :create

  before_validation { self.date = slot&.date }

  delegate :venue, to: :slot

  # The side that answers this booking.
  def responder_side
    initiated_by == "band" ? "venue" : "band"
  end

  # Accepts this booking and declines every other pending booking for the
  # same slot, and the band's other pending bookings on the same date.
  # Raises Booking::Conflict if the slot or the band is already booked; the
  # database indexes make that check safe under concurrent requests.
  def accept!
    transaction do
      raise Conflict, "This booking is no longer pending." unless pending?

      update!(status: "accepted")
      Booking.pending.where(slot_id: slot_id).where.not(id: id).update_all(status: "declined", updated_at: Time.current)
      Booking.pending.where(band_id: band_id, date: date).where.not(id: id).update_all(status: "declined", updated_at: Time.current)
    end
    true
  rescue ActiveRecord::RecordNotUnique
    raise Conflict, "This date is already booked."
  end

  def decline!
    raise Conflict, "This booking is no longer pending." unless pending?
    update!(status: "declined")
  end

  def cancel!
    raise Conflict, "Only pending or accepted bookings can be cancelled." unless pending? || accepted?
    update!(status: "cancelled")
  end

  private

  def slot_is_open
    errors.add(:slot, "is already booked") if slot && !slot.open?
  end
end
