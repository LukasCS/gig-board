#!/usr/bin/env bash
# Full check: install gems, run tests, run the double-booking race check,
# then start the app in production mode and request the main pages.
set -euo pipefail
cd "$(dirname "$0")/.."

PORT="${PORT:-3123}"
export SECRET_KEY_BASE="${SECRET_KEY_BASE:-$(ruby -rsecurerandom -e 'print SecureRandom.hex(64)')}"

echo "== bundle install"
bundle install --quiet

echo "== tests"
bin/rails db:test:prepare
bin/rails test

echo "== race check (development database)"
bin/rails db:prepare
bin/rails runner script/race_check.rb 20

echo "== production smoke test"
export RAILS_ENV=production FORCE_SSL=false
bin/rails db:prepare
bin/rails db:seed
bin/rails server -p "$PORT" -b 127.0.0.1 >/tmp/gig_board_server.log 2>&1 &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null || true' EXIT

for _ in $(seq 1 60); do
  curl -fs "http://127.0.0.1:$PORT/up" >/dev/null 2>&1 && break
  sleep 0.5
done

fail=0
for path in / "/?city=Iquique" /bands /venues /bands/1 /venues/1 /session/new /registration/new; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT$path")
  echo "GET $path -> $code"
  [ "$code" = "200" ] || fail=1
done
code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/dashboard")
echo "GET /dashboard (signed out) -> $code (expect 302)"
[ "$code" = "302" ] || fail=1

if [ "$fail" = "0" ]; then echo "CHECK PASSED"; else echo "CHECK FAILED"; exit 1; fi
