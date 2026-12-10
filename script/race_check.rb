# Double-booking race check. Run with:  bin/rails runner script/race_check.rb [workers]
#
# 1. One slot gets N pending requests from N bands; N separate OS processes
#    try to accept a different request at the same moment.
# 2. One band gets N pending requests at N venues on the same date; N
#    processes accept them at once.
# In both cases exactly one accept may succeed. The rest must get
# Booking::Conflict. Uses throwaway records that are deleted afterwards.
workers = Integer(ARGV.first || 20)
tag = "race-#{SecureRandom.hex(3)}"
created_users = []

def mk_user(tag, created)
  User.create!(email_address: "#{tag}-#{SecureRandom.hex(4)}@example.com", password: "race-pass-123").tap { created << _1 }
end

def race(bookings, workers)
  ActiveRecord::Base.connection_pool.disconnect!
  gate = Time.now + 1.0
  pids = bookings.first(workers).map do |b|
    fork do
      ActiveRecord::Base.establish_connection
      sleep [gate - Time.now, 0].max
      code = begin
        Booking.find(b.id).accept!
        0
      rescue Booking::Conflict
        3
      end
      exit!(code)
    end
  end
  results = pids.map { Process.wait2(_1).last.exitstatus }
  ActiveRecord::Base.establish_connection
  { accepted: results.count(0), conflicts: results.count(3), other: results.count { ![0, 3].include?(_1) } }
end

venue = Venue.create!(user: mk_user(tag, created_users), name: "#{tag} venue", city: "Iquique", capacity: 100)
slot = venue.slots.create!(date: Date.current + 400, fee_clp: 0)
bands = Array.new(workers) { |i| Band.create!(user: mk_user(tag, created_users), name: "#{tag} band #{i}", city: "Arica", genre: "Rock", members: 3) }
one_slot = bands.map { |b| Booking.create!(slot: slot, band: b, initiated_by: "band") }

band = bands.first
day = Date.current + 401
one_band = Array.new(workers) do |i|
  v = Venue.create!(user: mk_user(tag, created_users), name: "#{tag} venue #{i}", city: "Calama", capacity: 100)
  Booking.create!(slot: v.slots.create!(date: day, fee_clp: 0), band: band, initiated_by: "venue")
end

r1 = race(one_slot, workers)
r2 = race(one_band, workers)
db1 = slot.bookings.accepted.count
db2 = Booking.accepted.where(band: band, date: day).count

puts "One slot, #{workers} simultaneous accepts:      #{r1[:accepted]} accepted, #{r1[:conflicts]} refused, #{r1[:other]} errors; accepted rows in database: #{db1}"
puts "One band, one date, #{workers} simultaneous accepts: #{r2[:accepted]} accepted, #{r2[:conflicts]} refused, #{r2[:other]} errors; accepted rows in database: #{db2}"

created_users.each(&:destroy)
ok = r1[:accepted] == 1 && r2[:accepted] == 1 && db1 == 1 && db2 == 1 && r1[:other].zero? && r2[:other].zero?
puts ok ? "race check passed" : "race check FAILED"
exit(ok ? 0 : 1)
