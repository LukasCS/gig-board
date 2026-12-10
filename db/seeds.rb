# Demo data. Every band and venue here is made up.
# Run with: bin/rails db:seed   (SEED_BANDS / SEED_VENUES change the amounts)
if User.exists?
  puts "Seed data already present, nothing to do."
  return
end

srand(56)

BAND_WORDS_A = %w[Salitre Camanchaca Neblina Pampa Altiplano Cobre Desierto Oasis Tamarugo Guanaco
                  Vicuña Llareta Espejismo Huara Tirana Salar Duna Mineral Puna Litoral].freeze
BAND_WORDS_B = ["Eléctrico", "del Norte", "Nocturno", "Sónico", "Rojo", "de Fuego", "Salvaje", "Azul",
                "Primitivo", "del Puerto", "Cósmico", "Lento", "de Arena", "Polar", "Mecánico"].freeze
VENUE_KINDS = ["Sala", "Bar", "Club", "Centro Cultural", "Galpón", "Casa"].freeze
VENUE_NAMES = %w[Faro Muelle Oficina Caleta Pulpería Andén Bodega Mirador Socavón Cumbre Estación Ramada].freeze

bands_count = Integer(ENV.fetch("SEED_BANDS", 80))
venues_count = Integer(ENV.fetch("SEED_VENUES", 24))
password = "gigboard-demo"

ActiveRecord::Base.transaction do
  band_names = BAND_WORDS_A.product(BAND_WORDS_B).map { _1.join(" ") }.shuffle
  venue_names = VENUE_KINDS.product(VENUE_NAMES).map { _1.join(" ") }.shuffle

  bands = Array.new(bands_count) do |i|
    user = User.create!(email_address: i.zero? ? "band@example.com" : "band#{i}@example.com", password: password)
    Band.create!(user: user, name: band_names[i % band_names.size] + (i >= band_names.size ? " #{i / band_names.size + 1}" : ""),
                 city: NorthernChile::CITIES.sample, genre: NorthernChile::GENRES.sample,
                 members: rand(1..7), bio: "Demo band from the seed data.")
  end

  venues = Array.new(venues_count) do |i|
    user = User.create!(email_address: i.zero? ? "venue@example.com" : "venue#{i}@example.com", password: password)
    Venue.create!(user: user, name: venue_names[i % venue_names.size] + (i >= venue_names.size ? " #{i / venue_names.size + 1}" : ""),
                  city: NorthernChile::CITIES.sample, capacity: [60, 80, 120, 150, 200, 300, 500].sample,
                  bio: "Demo venue from the seed data.")
  end

  venues.each do |venue|
    (1..90).to_a.sample(rand(6..14)).sort.each do |days|
      slot = venue.slots.create!(date: Date.current + days, fee_clp: [0, 80_000, 120_000, 150_000, 250_000].sample)
      bands.sample(rand(0..3)).each do |band|
        Booking.create!(slot: slot, band: band, initiated_by: %w[band venue].sample, message: "Demo request.")
      end
    end
  end

  # Confirm about a quarter of the slots that have requests.
  Slot.joins(:bookings).distinct.find_each do |slot|
    next unless rand < 0.25
    begin
      slot.bookings.pending.first&.accept!
    rescue Booking::Conflict
      next
    end
  end
end

puts "Seeded #{Band.count} bands, #{Venue.count} venues, #{Slot.count} open dates, #{Booking.count} bookings " \
     "(#{Booking.accepted.count} confirmed)."
puts "Demo sign-ins: band@example.com and venue@example.com, password #{password}"
