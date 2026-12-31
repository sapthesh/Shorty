![Shorty — tiny URL shortener in Blood](assets/banner.webp)

<p align="center">
  <a href="https://github.com/sapthesh/Shorty/actions/workflows/ci.yml"><img src="https://github.com/sapthesh/Shorty/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/sapthesh/Shorty/commits"><img src="https://img.shields.io/github/last-commit/sapthesh/Shorty" alt="Last commit"></a>
  <a href="https://blood-lang.org"><img src="https://img.shields.io/badge/Blood-0.0.26-b91c1c" alt="Blood 0.0.26"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="License: MIT"></a>
  <a href="https://hits.sh/github.com/sapthesh/Shorty/"><img alt="Hits" src="https://hits.sh/github.com/sapthesh/Shorty.svg"/></a>
<a href="https://hits.sh/github.com/sapthesh/Shorty/"><img alt="Hits" src="https://hits.sh/github.com/sapthesh/Shorty.svg?view=today-total&color=fe7d37"/></a>
</p>

# Shorty — a tiny URL shortener in Blood 🩸

A tiny URL shortener written in [Blood](https://blood-lang.org) (Anomaly's systems
language, from the OpenCode team). One binary, HTTP + SQLite, no framework, no
JavaScript runtime on the server.

Built with Blood **0.0.26** (released Dec 2026, early pre-alpha). This is a
learning / community project, not production software — Blood's own docs say
not to use its crypto/TLS in production, and this server is plain HTTP
(only the admin side needs a token).

## What it does

- `GET /` — a small page: paste a long URL, get a short link with a copy
  button. Dark gothic horror: readable blackletter title (Pirata One,
  embedded in the binary, no webfont request), carved-stone inputs with
  a blood-red glow on focus, a double-framed card, red and black only,
  blood as the only motif — no skeletons, no beasts, nothing else.
  Blood falls as real canvas drops down the wall and the card face, each
  at its own speed and wandering sideways as it slides, leaving a fading
  trail behind it — the trail is where the drop has been, so the drop is
  never left behind by its own line. Drops that reach the bottom ripple
  the pool; a drop hangs from the title, the button bleeds when you
  submit, and clicking a button or a link makes a small blood splash at
  the click point, gone in half a second. Live stats in the footer: links created and
  total clicks — lifetime totals, so deleting a link never resets them.
- `POST /api/shorten` — `{"url": "https://example.com/long", "code": "hello"}`
  → `201 {"code": "hello", "short_url": "http://127.0.0.1:8080/hello", ...}`
  Omit `code` (or send `""`) and it picks a random 6-character base62 code.
  Duplicate custom code → `409`, bad URL → `400`.
- `GET /{code}` — `302` redirect to the destination, and counts the click
- `GET /admin` — the admin page (not linked anywhere). Enter the admin
  token to see recent links. The token is `SHORTY_ADMIN_TOKEN` on the
  server and is never in the page.
- `GET /api/links` — the 50 most recent links, newest first, with click
  counts. Needs the admin token as the `X-Admin-Token` header, else `401`.
- `DELETE /api/links/{code}` — delete a link (the admin page has a Delete
  button per row, with a confirm step). Same admin token, else `401`;
  deleting a code that does not exist → `404`. The short URL stops
  working right away.
- `GET /health` — `{"ok": true, "links": 3, "clicks": 5}` — lifetime
  totals kept in a `stats` table, so deleting a link never resets them

Links live in `shorty.db` (SQLite, created on first run). Restart the binary
and your links are still there.

## Run it

```sh
# install Blood (macOS Apple Silicon / Linux x86-64)
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

blood test          # 3 tests, in-memory SQLite
blood build --release -o shorty-bin
SHORTY_ADMIN_TOKEN="pick-a-long-random-token" ./shorty-bin   # shorty on http://0.0.0.0:8080
```

Without `SHORTY_ADMIN_TOKEN` the server still runs, but `/api/links` and
`/admin` stay locked (`401`) — set the token to use them. In Coolify, set
it under Environment Variables.

Then open http://localhost:8080, or:

```sh
curl -X POST http://localhost:8080/api/shorten \
  -H 'Content-Type: application/json' \
  -d '{"url": "https://example.com/a-very-long-link", "code": "hello"}'
curl -i http://localhost:8080/hello   # 302 -> https://example.com/a-very-long-link
```

## How it's built

One file, `main.blood` (~500 lines):

- `pkg/http` — a manual `http.App` layer: routes + `handle`, served with
  `http.serve_with(8080, http.ServeOptions { addr: http.ANY_ADDR }, ...)`
  so it listens on `0.0.0.0` — reachable from outside the machine, which is
  what a container / reverse proxy needs (plain `http.serve` only listens
  on `127.0.0.1`)
- `pkg/sql` + `pkg/sql.sqlite` — `sql.sqlite.Open("shorty.db", .{})`, typed
  `sql"..."` queries with bound parameters, `@derive(sql.Row)` for the `Link` struct
- `std.sys.Random` — OS random bytes for the 6-char codes
- `std.sys.Env` — the admin token comes from `SHORTY_ADMIN_TOKEN`;
  `/api/links` only answers when the `X-Admin-Token` header matches it,
  and `/admin` is a separate page that is not linked from the homepage
- The HTML pages are embedded in the binary as string constants; the only
  JavaScript is the pages' own `fetch` calls. The gothic title font
  (Pirata One, SIL Open Font License) is embedded as base64
  woff2 inside both pages, so the pages make no external requests at all
- `stats` table — `created` and `clicks` counters, bumped on every
  shorten and redirect and never decremented, so `/health` reports
  lifetime totals even after links are deleted

## Measured, not claimed

Verified live on Ubuntu 24.04, Blood 0.0.26, 29 Dec 2026:

- `blood check` — ok, `blood lint` — 0 findings, `blood test` — 3/3 passed
- Release binary: **5.6 MB**, one file, no runtime deps besides the `shorty.db` it creates
- Live curl test: custom + auto codes → `201`, duplicate → `409`, bad URL → `400`,
  redirect → `302` to the right destination, unknown code → `404`,
  two redirects → `clicks: 2` in `/api/links`
- One `POST /api/shorten` took ~1 ms on this VM; 50 sequential `GET /health`
  requests via curl took 365 ms total (most of that is curl starting up each time)
- Admin gate verified live: `/api/links` → `401` with no token and with a
  wrong token, `200` with the right one; `/admin` serves the login page
  while `/{code}` still redirects. Footer stats verified live: 2 links +
  3 clicks → `{"ok": true, "links": 2, "clicks": 3}`
- Delete verified live: `DELETE /api/links/d2` with the token →
  `200 {"deleted": "d2"}`, the link leaves the list, its short URL
  goes `404`, and the totals drop; without the token → `401`, deleting
  twice → `404`
- Gothic UI verified live: both pages serve the embedded Pirata One
  font (`data:font/woff2;base64`, no external request), and shorten /
  redirect / health / delete all still behave
- Blood rain verified by driving the page's real JavaScript in Node
  against canvas stubs (no headless browser on this machine, so the
  motion was checked this way, not by watching it render): drops fall
  at their own speeds, the trail fades behind each drop, drops that
  reach the bottom ripple the pool, the pool is redrawn every frame,
  and the click splash fires only on buttons and links, at the click
  point, with 7 droplets. The old SVG trails are gone — no `offset-path`
  or `walldrip`/`carddrip` code remains on either page
- Stats persistence verified live: 2 links + 3 clicks, delete the link
  that had 2 clicks → `/health` still reads
  `{"ok": true, "links": 2, "clicks": 3}` while the list and the short
  URL itself are gone. The same holds in `blood test` (4/4 passed,
  including a stats-survive-delete test)

## Limits (honest)

- Blood is early pre-alpha: no backward compatibility before 1.0, so this will
  need small fixes when Blood updates. It pins Blood 0.0.26 via `package.lock`.
- Plain HTTP. No TLS, no rate limiting, no expiry. Shortening a link is
  public by design — anyone who can reach the server can shorten.
  The link list is different: `/api/links` needs the admin token, and
  the token must be set on the server (`SHORTY_ADMIN_TOKEN`); without it
  the admin side stays locked.
- Custom codes are first-come, first-served; there is no delete or edit endpoint yet.

## Run it in Docker / Coolify

A `Dockerfile` is included: it builds the binary on Ubuntu 24.04 and ships
only the 5.6 MB binary on Ubuntu 24.04. It listens on `0.0.0.0:8080` and keeps
links in `/data/shorty.db` — mount a persistent volume at `/data` so links
survive redeploys.

In Coolify: create an Application from this repo, Build Pack **Dockerfile**,
port **8080**, add a persistent storage mounted at `/data`, set
`SHORTY_ADMIN_TOKEN` under Environment Variables (pick a long random token —
without it the admin side stays locked), and add a domain
(Coolify terminates TLS — Shorty itself stays plain HTTP inside). Health
check path is `/health`.

## Project layout

```
main.blood      # the whole app + tests
package.blood   # deps: http, sql, sql.sqlite (+ grants)
package.lock    # pinned to Blood 0.0.26
Dockerfile      # multi-stage build, runtime image is just the binary
.github/workflows/ci.yml   # check, lint, test, build on every push
```
