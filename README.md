# Shorty — a tiny URL shortener in Blood 🩸

A tiny URL shortener written in [Blood](https://blood-lang.org) (Anomaly's systems
language, from the OpenCode team). One binary, HTTP + SQLite, no framework, no
JavaScript runtime on the server.

Built with Blood **0.0.26** (released Dec 2026, early pre-alpha). This is a
learning / community project, not production software — Blood's own docs say
not to use its crypto/TLS in production, and this server is plain HTTP on
localhost.

## What it does

- `GET /` — a small page: paste a long URL, get a short link, see recent links
- `POST /api/shorten` — `{"url": "https://example.com/long", "code": "hello"}`
  → `201 {"code": "hello", "short_url": "http://127.0.0.1:8080/hello", ...}`
  Omit `code` (or send `""`) and it picks a random 6-character base62 code.
  Duplicate custom code → `409`, bad URL → `400`.
- `GET /{code}` — `302` redirect to the destination, and counts the click
- `GET /api/links` — the 50 most recent links, newest first, with click counts
- `GET /health` — `{"ok": true, "links": 3}`

Links live in `shorty.db` (SQLite, created on first run). Restart the binary
and your links are still there.

## Run it

```sh
# install Blood (macOS Apple Silicon / Linux x86-64)
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

cd shorty
blood test          # 3 tests, in-memory SQLite
blood build --release -o shorty-bin
./shorty-bin        # shorty on http://localhost:8080
```

Then open http://localhost:8080, or:

```sh
curl -X POST http://localhost:8080/api/shorten \
  -H 'Content-Type: application/json' \
  -d '{"url": "https://example.com/a-very-long-link", "code": "hello"}'
curl -i http://localhost:8080/hello   # 302 -> https://example.com/a-very-long-link
```

## How it's built

One file, `shorty/main.blood` (~300 lines):

- `pkg/http` — a manual `http.App` layer: routes + `handle`, `http.serve(8080)`
  (listens on `127.0.0.1` only; use `http.serve_with` + `http.ANY_ADDR` to expose it)
- `pkg/sql` + `pkg/sql.sqlite` — `sql.sqlite.Open("shorty.db", .{})`, typed
  `sql"..."` queries with bound parameters, `@derive(sql.Row)` for the `Link` struct
- `std.sys.Random` — OS random bytes for the 6-char codes
- The HTML page is embedded in the binary as a string constant; the only
  JavaScript is the page's own `fetch` calls

## Measured, not claimed

Verified live on Ubuntu 24.04, Blood 0.0.26, 29 Dec 2026:

- `blood check` — ok, `blood lint` — 0 findings, `blood test` — 3/3 passed
- Release binary: **5.6 MB**, one file, no runtime deps besides the `shorty.db` it creates
- Live curl test: custom + auto codes → `201`, duplicate → `409`, bad URL → `400`,
  redirect → `302` to the right destination, unknown code → `404`,
  two redirects → `clicks: 2` in `/api/links`
- One `POST /api/shorten` took ~1 ms on this VM; 50 sequential `GET /health`
  requests via curl took 365 ms total (most of that is curl starting up each time)

## Limits (honest)

- Blood is early pre-alpha: no backward compatibility before 1.0, so this will
  need small fixes when Blood updates. It pins Blood 0.0.26 via `package.lock`.
- Plain HTTP on localhost only. No TLS, no auth, no rate limiting, no expiry.
  Anyone who can reach it can shorten links and see all links.
- Custom codes are first-come, first-served; there is no delete or edit endpoint yet.

## Project layout

```
shorty/
  main.blood      # the whole app + tests
  package.blood   # deps: http, sql, sql.sqlite (+ grants)
  package.lock    # pinned to Blood 0.0.26
```
