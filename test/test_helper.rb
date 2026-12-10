ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module TestData
  PASSWORD = "secret-pass-123"

  def make_band(name: "Salitre Eléctrico", city: "Iquique", genre: "Rock", email: nil)
    user = User.create!(email_address: email || "#{name.parameterize}-#{SecureRandom.hex(3)}@example.com", password: PASSWORD)
    Band.create!(user: user, name: name, city: city, genre: genre, members: 4)
  end

  def make_venue(name: "Sala Faro", city: "Iquique", email: nil)
    user = User.create!(email_address: email || "#{name.parameterize}-#{SecureRandom.hex(3)}@example.com", password: PASSWORD)
    Venue.create!(user: user, name: name, city: city, capacity: 150)
  end

  def make_slot(venue, days_ahead: 10, fee: 100_000)
    venue.slots.create!(date: Date.current + days_ahead, fee_clp: fee)
  end
end

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)
    include TestData
  end
end

class ActionDispatch::IntegrationTest
  def sign_in(profile)
    post session_path, params: { email_address: profile.user.email_address, password: TestData::PASSWORD }
    assert_redirected_to root_url
  end
end
