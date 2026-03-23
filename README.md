# Empire Flippers Challenge

Rails app that syncs the current Empire Flippers marketplace inventory into PostgreSQL,
creates HubSpot deals, and exports the same listing data to Google Sheets once per day.

See [docs/sync-contract.md](/Users/admin/projects/ empireflippers/ef_challenge/docs/sync-contract.md) for the durable business rules, invariants, and debugging checklist that this sync must preserve.

## Challenge Breakdown

The Google Sheets challenge can be atomized into these requirements:

1. Pull the current public marketplace inventory that is actively `For Sale`.
2. Store that snapshot locally so the app can work from Postgres.
3. Reuse a single Google Sheet record instead of creating a new sheet every run.
4. On each export:
   clear the existing sheet contents, write the header row, then write one row per listing.
5. Export exactly these three fields:
   `Listing #`, `Listing Price`, `Summary`.
6. Keep HubSpot and Google Sheets aligned to the same current listing snapshot.
7. Run the full sync once per day through Sidekiq + sidekiq-scheduler.

## How It Works

1. `EmpireFlippersClient` calls the EF API with `listing_status=For Sale` and paginates through all pages.
2. `ListingsImportService` upserts the returned listings into PostgreSQL.
3. The import also removes rows that are no longer present in the current EF `For Sale` snapshot.
4. `HubspotDealSyncService` creates HubSpot deals for local listings that do not already have a linked deal.
5. `GoogleSheetExportService` reuses the stored spreadsheet reference, clears the sheet, writes the header row, and writes one row per listing.
6. `SyncAllJob` orchestrates import, HubSpot sync, and Google Sheets export.

## Prerequisites

- Ruby 3.3.6
- PostgreSQL 14+
- Redis (for Sidekiq)

## Setup

```bash
bundle install
cp .env.example .env   # then add your HUBSPOT_ACCESS_TOKEN
rails db:create db:migrate
```

Add Google OAuth config to `.env`:

```bash
GOOGLE_OAUTH_CLIENT_JSON_PATH=/absolute/path/to/google_oauth_client.json
GOOGLE_OAUTH_REDIRECT_URI=http://localhost:3000/google/oauth/callback
```

In Google Cloud, add this redirect URI to your OAuth client:

```text
http://localhost:3000/google/oauth/callback
```

Then authorize once in the browser:

```bash
bundle exec rails server
open http://localhost:3000/google/oauth/start
```

## Run

```bash
# Manual sync (imports listings + syncs HubSpot + exports Google Sheet)
rails runner "SyncAllJob.new.perform"

# Background worker with daily schedule
bundle exec sidekiq -C config/sidekiq.yml
```

## Tests

```bash
bundle exec rspec
```

## Architecture

```
app/services/
  empire_flippers_client.rb    # EF Public Listings API client (current For Sale inventory only)
  listings_import_service.rb   # API -> Postgres snapshot sync
  hubspot_client.rb            # HubSpot Deals API wrapper
  hubspot_deal_sync_service.rb # Postgres -> HubSpot deals (with dedup)
  google_oauth_client_factory.rb
  google_sheets_client.rb
  google_sheet_export_service.rb # Postgres -> Google Sheets export
app/jobs/
  sync_all_job.rb              # Orchestrator: import + HubSpot + Google Sheets, runs daily
app/controllers/
  google_oauth_controller.rb   # Starts/completes Google OAuth flow
  listings_controller.rb       # Dashboard for current sync state
app/models/
  google_sheet_export.rb       # Stores refresh token + spreadsheet reference
```

## Requirement Mapping

| Requirement | Implementation |
|----------|-------|
| Use Google Sheets API | `GoogleOauthClientFactory`, `GoogleSheetsClient`, `GoogleSheetExportService` |
| Reuse one spreadsheet | `google_sheet_exports` table stores `spreadsheet_id` and `spreadsheet_url` |
| Clear and rewrite sheet each run | `GoogleSheetExportService#call` |
| Header row is `Listing #`, `Listing Price`, `Summary` | `GoogleSheetExportService::HEADER_ROW` |
| One row per listing | `GoogleSheetExportService#export_rows` |
| Keep export aligned with current live inventory | EF client imports only `listing_status=For Sale`; import removes stale rows |
| Run daily | `SyncAllJob` via Sidekiq scheduler |

## Verification

Useful commands to verify the current snapshot:

```bash
# Current live EF inventory count
bin/rails runner 'response = HTTParty.get(EmpireFlippersClient::API_URL, query: { listing_status: "For Sale", limit: 100 }, timeout: 30); puts response.parsed_response.fetch("data", {}).fetch("count")'

# Local DB snapshot count
bin/rails runner 'puts Listing.count'

# Local HubSpot-linked rows
bin/rails runner 'puts Listing.where.not(hubspot_deal_id: nil).count'

# Current Google Sheet export record (safe subset, no refresh token)
bin/rails runner 'export = GoogleSheetExport.current; pp export.attributes.slice("spreadsheet_id", "spreadsheet_url", "last_exported_at", "updated_at")'
```

The root dashboard at `/` also shows the current local snapshot, HubSpot sync counts, and the stored Google Sheet link.

## Deal Properties

| Property | Value |
|----------|-------|
| Deal Name | "Listing #{listing_number}" |
| Amount | listing_price |
| Close Date | 30 days from sync time |
| Description | listing summary |

## Submission Checklist

- Share the Google Sheet with `beng@empireflippers.com`
- Push the code to GitHub / Bitbucket / GitLab
- Email the repository link to `beng@empireflippers.com`
