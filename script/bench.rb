# Response-time check against a running server.
#   ruby script/bench.rb http://127.0.0.1:3000 [requests_per_page] [concurrency]
# Sends GET requests to the main public pages and prints p50/p95/p99 and
# requests per second for each.
require "net/http"
require "uri"

base = URI(ARGV[0] || "http://127.0.0.1:3000")
per_page = Integer(ARGV[1] || 500)
concurrency = Integer(ARGV[2] || 4)

pages = {
  "open dates (all cities)" => "/",
  "open dates in Iquique" => "/?city=Iquique",
  "bands, filtered" => "/bands?genre=Rock",
  "venues" => "/venues",
  "one venue" => "/venues/1",
  "one band" => "/bands/1"
}

def pct(sorted, p) = sorted[[(p * sorted.size).floor, sorted.size - 1].min]

pages.each do |label, path|
  times = Queue.new
  errors = Queue.new
  queue = Queue.new
  per_page.times { queue << path }
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  threads = Array.new(concurrency) do
    Thread.new do
      Net::HTTP.start(base.host, base.port) do |http|
        while (p = (queue.pop(true) rescue nil))
          t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          res = http.get(p)
          times << (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000
          errors << res.code unless res.code == "200"
        end
      end
    end
  end
  threads.each(&:join)
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
  sorted = Array.new(times.size) { times.pop }.sort
  printf("%-24s %4d req  p50 %6.1f ms  p95 %6.1f ms  p99 %6.1f ms  %6.0f req/s  non-200: %d\n",
         label, sorted.size, pct(sorted, 0.5), pct(sorted, 0.95), pct(sorted, 0.99), sorted.size / elapsed, errors.size)
end
