# Gig Board

A booking board for bands and venues in northern Chile (Arica to Coquimbo).
Venues post the dates they have open. Bands request a date, or a venue invites
a band to one. The other side accepts or declines. The database makes double
booking impossible: one date at a venue can have only one confirmed band, and
one band can have only one confirmed show per day.

Built with Ruby on Rails 8.1 and SQLite. No paid services.

## What it does

- Sign up as a band or as a venue (one account is one or the other).
- Venues post open dates with a fee in Chilean pesos, or "to agree".
- Anyone can browse open dates by city and date range, and browse bands by
  city and genre.
- Bands send requests for open dates. Venues send invitations to bands.
- Only the side that received a request can accept or decline it. Either side
  can cancel.
- Accepting one booking declines the other pending requests for that date at
  that venue, and the band's other pending requests on the same day.
- Each side has a dashboard with incoming requests, sent requests and confirmed
  shows.

## How double booking is prevented

Two partial unique indexes in SQLite:

```sql
CREATE UNIQUE INDEX one_accepted_booking_per_slot
  ON bookings (slot_id) WHERE status = 'accepted';
CREATE UNIQUE INDEX one_accepted_booking_per_band_per_date
  ON bookings (band_id, date) WHERE status = 'accepted';
```

`Booking#accept!` runs in a transaction. If two accepts race, the second insert
fails on the index and the app turns that into a clear message ("This date is
already taken") instead of an error page. The race check below tests this with
20 separate operating-system processes accepting at the same moment.

## Run it

Needs Ruby 3.3 and SQLite.

```bash
bundle install
bin/rails db:prepare     # creates the database and loads the demo data
bin/rails server
```

Open http://localhost:3000. Demo sign-ins (password `gigboard-demo`):

- `band@example.com` (a band)
- `venue@example.com` (a venue)

Every band and venue in the demo data is made up. The seed creates 80 bands,
24 venues, 238 open dates and 352 bookings (44 confirmed).

Production mode needs `SECRET_KEY_BASE` set. HTTPS is forced unless
`FORCE_SSL=false`.

## Checks

```bash
scripts/check.sh
```

This installs gems, runs the tests, runs the race check, then starts the app
in production mode and requests the main pages. Last run: `CHECK PASSED`.

| Check | Result |
| --- | --- |
| Tests (`bin/rails test`) | 23 tests, 74 assertions, 0 failures |
| Race check, one date, 20 processes accept at once | 1 accepted, 19 refused, 0 errors |
| Race check, one band on one day at 20 venues, 20 processes accept at once | 1 accepted, 19 refused, 0 errors |
| Brakeman security scan | 1 warning: the Ruby version used for testing (3.3.6) has a known issue; use the newest Ruby 3.3 release |

## Measured speed

Raw output is in `bench-results/`. `script/bench.rb` against the app in production mode (Puma, 3 threads, demo
data, SQLite) on a 4-vCPU Xeon 2.10 GHz machine with 16 GB RAM. Times in ms.

One request at a time, 300 requests per page:

| Page | p50 | p95 | p99 | req/s |
| --- | --- | --- | --- | --- |
| Open dates, all cities | 28.3 | 74.8 | 85.5 | 27 |
| Open dates, Iquique | 7.1 | 10.1 | 15.7 | 135 |
| Bands, filtered by genre | 4.6 | 6.3 | 8.4 | 204 |
| Venues | 4.5 | 6.1 | 7.5 | 214 |
| One venue | 8.7 | 11.9 | 15.0 | 111 |
| One band | 4.3 | 5.8 | 7.0 | 224 |

Four at a time, 500 requests per page:

| Page | p50 | p95 | p99 | req/s |
| --- | --- | --- | --- | --- |
| Open dates, all cities | 109.9 | 162.9 | 171.4 | 34 |
| Open dates, Iquique | 34.0 | 41.1 | 48.8 | 115 |
| Bands, filtered by genre | 25.9 | 33.1 | 36.9 | 150 |
| Venues | 26.0 | 30.8 | 33.7 | 152 |
| One venue | 40.9 | 47.1 | 51.2 | 97 |
| One band | 23.4 | 28.8 | 32.6 | 168 |

No request returned anything other than 200 in any run. The all-cities page
is the slowest because it lists all 238 open dates on one page.

To measure again:

```bash
SECRET_KEY_BASE=$(bin/rails secret) RAILS_ENV=production FORCE_SSL=false bin/rails db:prepare
SECRET_KEY_BASE=$(bin/rails secret) RAILS_ENV=production FORCE_SSL=false bin/rails server -p 3100 &
ruby script/bench.rb http://127.0.0.1:3100 500 4
```

## Code map

- `app/models/booking.rb`: status rules, `accept!`, `decline!`, `cancel!`
- `db/migrate/`: tables and the two partial unique indexes
- `app/controllers/bookings_controller.rb`: who may accept, decline or cancel
- `app/controllers/dashboards_controller.rb`: band and venue dashboards
- `script/race_check.rb`: the multi-process double-booking test
- `script/bench.rb`: the speed measurement
- `test/`: model and full-flow tests

## License

MIT
