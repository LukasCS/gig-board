require "test_helper"

class BookingFlowTest < ActionDispatch::IntegrationTest
  setup do
    @venue = make_venue(name: "Sala Faro", city: "Iquique")
    @slot = make_slot(@venue, days_ahead: 12, fee: 150_000)
    @band = make_band(name: "Salitre Eléctrico", city: "Iquique")
  end

  test "home page lists open dates with the fee in Chilean pesos" do
    get root_path
    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(@slot)}", text: /Sala Faro.*\$150\.000/m
  end

  test "home page filters by city" do
    get root_path(city: "Arica")
    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(@slot)}", count: 0
  end

  test "signing up as a band creates the account and the profile" do
    assert_difference -> { User.count } => 1, -> { Band.count } => 1 do
      post registration_path, params: {
        kind: "band",
        user: { email_address: "new@example.com", password: "long-enough-1" },
        band: { name: "Duna Polar", city: "Calama", genre: "Metal", members: 3 }
      }
    end
    assert_redirected_to dashboard_path
    follow_redirect!
    assert_select "h1", "Duna Polar"
  end

  test "a failed sign-up saves nothing" do
    assert_no_difference -> { User.count } do
      post registration_path, params: {
        kind: "venue",
        user: { email_address: "v@example.com", password: "long-enough-1" },
        venue: { name: "", city: "Lima", capacity: 0 }
      }
    end
    assert_response :unprocessable_entity
  end

  test "band requests a date, venue accepts, both see the show" do
    sign_in @band
    post bookings_path, params: { slot_id: @slot.id, message: "We play desert rock." }
    booking = Booking.last
    assert_equal "band", booking.initiated_by

    # The band cannot accept its own request.
    post accept_booking_path(booking)
    assert booking.reload.pending?

    delete session_path
    sign_in @venue
    get dashboard_path
    assert_select "##{ActionView::RecordIdentifier.dom_id(booking)}", text: /Salitre Eléctrico/
    post accept_booking_path(booking)
    assert booking.reload.accepted?

    get band_path(@band)
    assert_select "li", text: /Sala Faro/
    get root_path
    assert_select "##{ActionView::RecordIdentifier.dom_id(@slot)}", count: 0
  end

  test "venue invites a band, band declines" do
    sign_in @venue
    post bookings_path, params: { slot_id: @slot.id, band_id: @band.id, message: "Play our anniversary?" }
    booking = Booking.last
    assert_equal "venue", booking.initiated_by

    delete session_path
    sign_in @band
    post decline_booking_path(booking)
    assert booking.reload.declined?
  end

  test "a venue cannot invite a band to another venue's date" do
    other = make_venue(name: "Bar Muelle")
    sign_in other
    post bookings_path, params: { slot_id: @slot.id, band_id: @band.id }
    assert_response :not_found
    assert_equal 0, Booking.count
  end

  test "strangers cannot answer or cancel a booking" do
    booking = Booking.create!(slot: @slot, band: @band, initiated_by: "band")
    stranger = make_band(name: "Neblina Azul")
    sign_in stranger
    post accept_booking_path(booking)
    post cancel_booking_path(booking)
    assert booking.reload.pending?
  end

  test "only venues can add open dates" do
    sign_in @band
    post slots_path, params: { slot: { date: Date.current + 20, fee_clp: 0 } }
    assert_redirected_to root_path
    assert_equal 1, Slot.count
  end

  test "signed-out visitors are sent to sign in for the dashboard" do
    get dashboard_path
    assert_redirected_to new_session_path
  end
end
