# Changelog

## Unreleased

- Connectors: add keyless adapters for BGS open geoscience WMS, Elexon system
  prices, The Gazette notices, legislation search, the NESO catalogue, ONS
  geography, UK Parliament committees, and UKRI Gateway to Research awards.
- Ports: add Python and Ruby `ukdata` packages for all 37 keyless adapters,
  with fetchers, parsers, committed fixtures, and offline tests. The old NZ
  copies and their publishing workflows stay removed.
- Ports: add `ons-beta-observations`, `orr-data-portal`, and
  `natural-england-datasets` to the Python and Ruby packages, so both port
  registries match the TypeScript registry.
- MCP: add named tools for every registered source, probe only the source ids a caller asks for, and reject unknown ids.
- `data-gov-uk-ckan`: search the Data.gov.uk CKAN catalogue for UK public
  datasets, with publisher, licence, resource count, and tags. Keyless, checked
  live on 2026-11-05.
- `gov-uk-content`: read one GOV.UK content item by path, with taxons,
  publishing organisations, and dates. Keyless, checked live on 2026-11-07.

## 0.1.5 (2026-11-03)

- `tfl-line-status`: retry retryable failures (HTTP 429 and 5xx) with
  exponential backoff, so a transient TfL 503 does not fail a live smoke run.

## 0.1.4 (2026-11-03)

- `police-crimes`: retry a month that answers HTTP 429 with exponential
  backoff, so a production build reads live data instead of falling back to
  the committed snapshot when the free API rate-limits the build runner.
- `httpGet`: callers can opt into retries for retryable failures. Adapters
  that do not ask for them keep one attempt.

## 0.1.3 (2026-11-03)

- Fix the ArcGIS statistics schema for Zod 4 and update the transitive
  body-parser package to clear the high audit finding.
- Keep the registry's live probe suite stable as time moves the carbon
  intensity window past its committed fixture.

- `carbon-intensity`: the default window now ends at the start of yesterday
  rather than today. The API fills in actual readings for the newest half hours
  after a short lag, so a window ending at today's start could hold null
  actuals just after midnight UTC.
- `neso-generation-mix`: half-hourly Great Britain generation by fuel from the
  National Energy System Operator's open data portal, with the fuel shares,
  the cleanest and dirtiest half hours, and the low-carbon share of a week of
  readings. Keyless, checked live on 2026-10-18 (NESO Open Data Licence).
- `packages/uk-sources` 0.1.1: eleven new keyless adapters, each checked live on
  2026-10-05 with a committed fixture, unit test, and registry entry:
  `postcode-lookup`, `explore-education-statistics`, `london-datastore`,
  `tna-discovery`, `ukhsa-dashboard`, `nomis`, `fingertips-indicators`,
  `find-a-tender`, `tfl-line-status`, `public-health-scotland`, and
  `nhsbsa-ckan`. The root and `uk-sources` versions move to 0.1.1, still in the
  0.1.x range that `uk-mcp` depends on.
- `parliament-seats`: the UK Parliament Members API state of the parties in the
  Commons and the Lords, with the seats each party holds and the members
  counted behind them (Open Parliament Licence v3.0).
- Merged `main`. The FSA food hygiene registers and the TfL cycle hire docking
  stations join `packages/uk-sources`, so the API and the CLI now list five UK
  adapters instead of three.
- Scope: every package is now `@uk-open-data-connectors/*`, replacing the old NZ
  scope, and the CLI binary is `ukdata` (was `nzdata`). No reference to the old
  scope is left anywhere in the repo.
- Removed `packages/nz-sources` and `packages/stats-nz`, along with the
  API routes and CLI commands that served them. The API and CLI now serve the
  UK adapters: `/api/flood/stations`, `/api/flood/readings`, and
  `/api/ons/datasets`.
- Root scripts: `build` builds `packages/uk-sources` and `packages/cli`. The
  broken root `typecheck` script is gone; `npm run type-check` runs each
  package's own check.
- CI: the coverage artifact path lists the packages that exist.
- DigitalNZ media search: `nzdata media --query <q> --type <type>` and
  `GET /api/digitalnz/media?q=<q>&type=<type>` for images, newspapers,
  videos, audio, literature, and artwork, with preview image URLs. Mirrored
  in the Python and Ruby ports (`search_digital_nz_media`)
- Template sync: `scripts/sync-from-template.mjs` + local
  `template-manifest.json` pull relevant quality-gate files from
  `olitreadwell/template` (issue templates, security checks, code review,
  audit docs) without importing the Next.js/pnpm stack
- CI: smoke tests probe DigitalNZ keyless (the stored key is rejected with
  HTTP 403); code review job runs only when an LLM key is configured
- TS: publishable npm build pipeline (`npm run build`, `tsconfig.build.json`,
  `publish-npm.yml`) - merged from `chore/ts/npm_build_pipeline/5`
- Ruby: CI matrix across Ruby 3.0 and 3.3 with gem build validation -
  merged from `chore/ruby/ci_matrix/7`
- Renovate: `renovate.json` with `config:recommended`
- Connectors: five new keyless adapters - ArcGIS Hub open data (Auckland, Wellington, Canterbury, NZTA), LAWA river quality sites, MfE Data Service, LRIS land and soil layers, Waka Kotahi holiday hotspots
- API: CORS enabled by default (`CORS_ORIGIN` override), per-IP rate limiting (`RATE_LIMIT_MAX` / `RATE_LIMIT_WINDOW_MS`), zod validation on the probe route, and an OpenAPI contract test that keeps routes and the spec in sync
- Ops: `CONTRIBUTING.md`, per-source connector reference in the README, `npm run audit`, and an advisory dependency audit job in CI
- CI: scheduled nightly live smoke workflow (`smoke.yml`) against the real NZ APIs, plus manual `workflow_dispatch`
- Dockerfile: containerized API with non-root user, health check, and run steps in the README
- API: structured JSON request logs, `/metrics` in Prometheus format, and optional Sentry error tracking (`SENTRY_DSN`, off by default)
- API: e2e test boots the real server over HTTP; error responses are clean JSON
- Docs: plain-language architecture, security, glossary, and releasing guides; `AGENTS.md` rewritten for LLM agents; JSDoc added to every public export
- CI: `v*` tags now create a GitHub Release with auto-generated notes
- Dependencies pinned to exact versions in every `package.json`; `npm run check` now enforces the coverage gate locally
- Python port: pinned deps + `uv.lock`, `ruff` lint, `mypy` type check, coverage gate in CI
- Ruby port: `rubocop` lint, SimpleCov coverage gate in CI (`bundle exec rake check`)
- `npm run check` now includes `format:check`; CI gained a format check job

## 0.1.0 (2026-08-24)

- Initial release: TypeScript connectors with HTTP API and CLI wrappers
- Python port (`nzdata` on PyPI) and Ruby port (`nzdata` gem)
