"""Checks everything a visitor is told, against the real thing.

    python scripts/see_it_run.py           checks and the app in Chrome
    python scripts/see_it_run.py --bench   the same, plus script/bench.rb as in the README (one and four at a time)

1. In Docker (ruby:3.3, limited to 4 CPUs) on a copy of the project: scripts/check.sh (bundle install, the tests,
   the 20-process race check, production smoke test of the main pages) and Brakeman.
2. With --bench: the app in production mode and script/bench.rb with 300 requests one at a time and 500 four at a
   time, in the same container.
3. The app in Chrome, in production mode in Docker, with the demo accounts from db/seeds.rb: the open dates list
   and the city filter; the band signs in and asks for one of the demo venue's dates; the venue signs in, sees the
   request and accepts it; the request then says Accepted and the date says it is booked.

The app needs its server, so there is no published page to check. Needs Docker, Playwright and Chrome.
Exit code 1 when a check fails.
"""
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.request

from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
RUBY = "ruby:3.3"
LIVE = "gigboard-see-it-run"
GEMS = "gigboard-bundle:/usr/local/bundle"
COPY = ("apt-get update -qq >/dev/null && apt-get install -y -qq sqlite3 >/dev/null 2>&1; mkdir /w && cd /src &&"
        " tar --exclude=./tmp --exclude=./log --exclude='*.sqlite3' -cf - . | tar -xf - -C /w && cd /w && mkdir -p tmp log storage")
PASSWORD = "gigboard-demo"  # the demo password written in README.md and db/seeds.rb
results = []
RECORD = os.environ.get("RECORD_SHOTS")   # set by tools/record_run.py: the whole check output and more pictures


def snap(page, name):
    if RECORD:
        page.screenshot(path=str(pathlib.Path(RECORD) / f"{name}.png"), full_page=True)


def check(name, good, detail=""):
    results.append(bool(good))
    print(("ok   " if good else "FAIL ") + name, detail, flush=True)


def docker_checks(bench):
    script = COPY + " && ruby --version && scripts/check.sh > /tmp/check.txt 2>&1; echo \"check exit $?\"; cat /tmp/check.txt; bin/brakeman -q --no-pager 2>&1 | tail -25"
    if bench:
        script += ("; export SECRET_KEY_BASE=$(ruby -rsecurerandom -e 'print SecureRandom.hex(64)') RAILS_ENV=production FORCE_SSL=false;"
                   " bin/rails db:prepare >/dev/null; (bin/rails server -p 3100 -b 127.0.0.1 >/tmp/bench-server.log 2>&1 &);"
                   " for i in $(seq 1 60); do curl -fs http://127.0.0.1:3100/up >/dev/null && break; sleep 0.5; done;"
                   " echo '== bench 300 1'; ruby script/bench.rb http://127.0.0.1:3100 300 1; echo '== bench 500 4'; ruby script/bench.rb http://127.0.0.1:3100 500 4")
    ran = subprocess.run(["docker", "run", "--rm", "--cpus=4", "-v", f"{ROOT}:/src:ro", "-v", GEMS, RUBY, "bash", "-c", script],
                         capture_output=True, timeout=3000)
    said = ran.stdout.decode("utf-8", "replace")
    if RECORD:
        print(said, flush=True)
    if not said.strip():
        print(f"     docker exit {ran.returncode}: {ran.stderr.decode('utf-8', 'replace')[-1500:]}")
    print("     " + (re.search(r"ruby \S+", said) or re.search(r"$", said)).group(0))
    tests = re.search(r"(\d+) runs, (\d+) assertions, 0 failures, 0 errors", said)
    check("bin/rails test passes", tests, tests.group(0) if tests else said[-2500:])
    races = re.findall(r".*accepted.*refused.*", said)
    for line in races:
        print("     race check: " + line.strip())
    check("scripts/check.sh passes: tests, race check, production pages", "check exit 0" in said and "CHECK PASSED" in said, "")
    warnings = re.search(r"Security Warnings: (\d+)", said)
    print("     brakeman: " + (warnings.group(0) if warnings else "no summary line"))
    if bench:
        print(said[said.find("== bench 300 1"):][:3000])


def sign_in(page, base, email):
    page.goto(base + "/session/new")
    page.fill("input[name=email_address]", email)
    page.fill("input[name=password]", PASSWORD)
    with page.expect_response(lambda r: r.request.method == "POST" and r.url.endswith("/session")) as answer:
        page.click("form input[type=submit][value='Sign in']")
    page.wait_for_url(lambda u: not u.endswith("/session/new"), timeout=10000)
    page.wait_for_load_state()
    return answer.value.status


def sign_out(page):
    with page.expect_navigation():
        page.click("button:has-text('Sign out'), input[value='Sign out']")


def in_chrome(browser):
    subprocess.run(["docker", "rm", "-f", LIVE], capture_output=True, timeout=60)
    script = (COPY + " && bundle install --quiet && export SECRET_KEY_BASE=$(ruby -rsecurerandom -e 'print SecureRandom.hex(64)')"
              " RAILS_ENV=production FORCE_SSL=false && bin/rails db:prepare >/dev/null && exec bin/rails server -p 3000 -b 0.0.0.0")
    started = subprocess.run(["docker", "run", "-d", "--name", LIVE, "-p", "127.0.0.1:13056:3000", "-v", f"{ROOT}:/src:ro", "-v", GEMS, RUBY, "bash", "-c", script],
                             capture_output=True, timeout=300)
    if started.returncode:
        check("the app starts in Docker", False, started.stderr.decode(errors="replace")[-300:])
        return
    base = "http://127.0.0.1:13056"
    try:
        up = False
        for _ in range(600):
            try:
                up = urllib.request.urlopen(base + "/up", timeout=2).status == 200
                break
            except OSError:
                time.sleep(1)
        check("the app starts in production mode in Docker", up)
        if not up:
            print(subprocess.run(["docker", "logs", LIVE], capture_output=True, timeout=60).stdout.decode(errors="replace")[-1500:])
            return
        problems = []
        page = browser.new_page(viewport={"width": 1200, "height": 900})
        page.on("pageerror", lambda e: problems.append(str(e)))
        page.goto(base + "/")
        everywhere = page.locator("table.list tbody tr").count()
        page.goto(base + "/?city=Iquique")
        iquique = page.locator("table.list tbody tr").count()
        cities = set(page.locator("table.list tbody tr td:nth-child(3)").all_text_contents())
        check("the open dates are listed and the city filter narrows them", 0 < iquique < everywhere and cities == {"Iquique"},
              f"{everywhere} open dates, {iquique} in Iquique")
        page.screenshot(path=ROOT / "docs" / "open-dates.png")

        sign_in(page, base, "venue@example.com")
        page.goto(base + "/dashboard")
        venue = page.text_content("h1")
        page.goto(base + "/venues")
        venue_path = page.get_by_role("link", name=venue, exact=True).first.get_attribute("href")
        sign_out(page)
        check("the demo venue signs in and sees its dashboard", bool(venue), venue)

        sign_in(page, base, "band@example.com")
        page.goto(base + venue_path)
        details = page.locator("a:has-text('Details')")
        asked = None
        note = f"see_it_run {int(time.time())}"
        for href in [details.nth(i).get_attribute("href") for i in range(details.count())]:
            page.goto(base + href)
            if page.locator("input[value='Ask for this date']").count():
                asked = page.url
                page.fill("textarea[name=message]", note)
                with page.expect_navigation():
                    page.click("input[value='Ask for this date']")
                break
        check("the demo band asks for one of the venue's open dates", asked is not None,
              asked or f"{details.count()} open dates on {venue_path}; last date page: {' '.join(page.text_content('main').split())[:300]}")
        if not asked:
            return
        page.goto(base + "/dashboard")
        row = page.locator("tr", has_text=note)
        check("the band's dashboard shows the request as pending", row.count() == 1 and "Pending" in row.text_content(), (row.text_content() or "").split())
        snap(page, "band-dashboard")
        sign_out(page)

        sign_in(page, base, "venue@example.com")
        page.goto(base + "/dashboard")
        row = page.locator("tr", has_text=note)
        check("the venue sees the band's request with Accept and Decline", row.count() == 1 and row.locator("button:has-text('Accept'), input[value='Accept']").count() == 1)
        with page.expect_navigation():
            row.locator("button:has-text('Accept'), input[value='Accept']").click()
        page.goto(base + "/dashboard")
        row = page.locator("tr", has_text=note)
        check("Accept books the show: the request now says Accepted", "Accepted" in (row.text_content() or ""), " ".join((row.text_content() or "").split()))
        page.screenshot(path=ROOT / "docs" / "venue-dashboard.png", full_page=True)
        page.goto(asked)
        check("the date now says it is booked", "This date is booked." in page.text_content("body"))
        snap(page, "date-booked")
        sign_out(page)
        check("no script errors", not problems, "; ".join(problems))
    finally:
        subprocess.run(["docker", "rm", "-f", LIVE], capture_output=True, timeout=60)


def main():
    docker_checks("--bench" in sys.argv)
    (ROOT / "docs").mkdir(exist_ok=True)
    with sync_playwright() as p:
        browser = p.chromium.launch(channel="chrome", headless=True)
        in_chrome(browser)
        browser.close()
    print(sum(results), "of", len(results))
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
