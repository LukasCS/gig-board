require "test_helper"

class BookingTest < ActiveSupport::TestCase
  setup do
    @venue = make_venue
    @slot = make_slot(@venue)
    @band = make_band
    @other_band = make_band(name: "Neblina Azul")
  end

  test "copies the slot date and starts pending" do
    booking = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    assert_equal @slot.date, booking.date
    assert booking.pending?
    assert_equal "venue", booking.responder_side
  end

  test "a band can ask for a slot only once" do
    Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    dup = Booking.new(slot: @slot, band: @band, initiated_by: "venue")
    assert_not dup.valid?
  end

  test "accepting declines the other pending requests for the same slot" do
    mine = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    theirs = Booking.create!(slot: @slot, band: @other_band, initiated_by: "band")

    mine.accept!

    assert mine.reload.accepted?
    assert theirs.reload.declined?
    assert_not @slot.reload.open?
  end

  test "accepting declines the band's other pending requests on the same date" do
    other_venue = make_venue(name: "Bar Muelle")
    same_day = make_slot(other_venue, days_ahead: 10)
    here = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    there = Booking.create!(slot: same_day, band: @band, initiated_by: "band")

    here.accept!

    assert there.reload.declined?
  end

  test "a booked slot takes no new requests" do
    Booking.create!(slot: @slot, band: @band, initiated_by: "band").accept!
    late = Booking.new(slot: @slot, band: @other_band, initiated_by: "band")
    assert_not late.valid?
    assert_includes late.errors[:slot], "is already booked"
  end

  test "the database refuses a second accepted booking for one slot" do
    Booking.create!(slot: @slot, band: @band, initiated_by: "band").accept!
    sneaky = Booking.new(slot: @slot, band: @other_band, date: @slot.date, initiated_by: "band", status: "pending")
    sneaky.save!(validate: false)
    assert_raises(Booking::Conflict) { sneaky.accept! }
    assert_equal 1, @slot.bookings.accepted.count
  end

  test "the database refuses to book one band twice on one date" do
    other_venue = make_venue(name: "Bar Muelle")
    same_day = make_slot(other_venue, days_ahead: 10)
    Booking.create!(slot: @slot, band: @band, initiated_by: "band").accept!
    second = Booking.new(slot: same_day, band: @band, date: same_day.date, initiated_by: "venue", status: "pending")
    second.save!(validate: false)
    assert_raises(Booking::Conflict) { second.accept! }
  end

  test "only pending bookings can be accepted or declined" do
    booking = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    booking.decline!
    assert_raises(Booking::Conflict) { booking.accept! }
    assert_raises(Booking::Conflict) { booking.decline! }
  end

  test "cancelling a confirmed show opens the slot again" do
    booking = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    booking.accept!
    booking.cancel!
    assert @slot.reload.open?
  end
end
