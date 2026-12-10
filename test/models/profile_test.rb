require "test_helper"

class ProfileTest < ActiveSupport::TestCase
  test "cities and genres must come from the lists" do
    user = User.create!(email_address: "x@example.com", password: PASSWORD)
    band = Band.new(user: user, name: "X", city: "Santiago", genre: "Polka", members: 3)
    assert_not band.valid?
    assert band.errors[:city].any?
    assert band.errors[:genre].any?
  end

  test "one account runs a band or a venue, not both" do
    band = make_band
    venue = Venue.new(user: band.user, name: "Sala Doble", city: "Arica", capacity: 50)
    assert_not venue.valid?
    assert_includes venue.errors[:user], "already runs a band"
  end

  test "slots cannot be in the past or repeat a date at one venue" do
    venue = make_venue
    assert_not venue.slots.new(date: Date.current - 1).valid?
    make_slot(venue, days_ahead: 3)
    assert_not venue.slots.new(date: Date.current + 3).valid?
  end

  test "open dates exclude booked and past slots and filter by city" do
    iquique = make_venue(city: "Iquique")
    arica = make_venue(name: "Bar Andén", city: "Arica")
    free = make_slot(iquique, days_ahead: 5)
    booked = make_slot(iquique, days_ahead: 6)
    far = make_slot(arica, days_ahead: 5)
    Booking.create!(slot: booked, band: make_band, initiated_by: "band").accept!

    open_in_iquique = Slot.open.upcoming.in_city("Iquique")
    assert_includes open_in_iquique, free
    assert_not_includes open_in_iquique, booked
    assert_not_includes open_in_iquique, far
  end
end
