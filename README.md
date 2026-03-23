# Empire Flippers Challenge

Rails app that syncs Empire Flippers marketplace listings to HubSpot deals.
It also exports listing data to a Google Sheet once per day.

## How it works

1. Fetches public listings from the Empire Flippers API
2. Stores listing data in PostgreSQL
3. Creates HubSpot Deal objects for all "For Sale" listings
4. Exports listing number, price, and summary to Google Sheets
5. Runs daily via Sidekiq + sidekiq-scheduler
6. Deduplication: tracks `hubspot_deal_id` locally + verifies via HubSpot search API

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
# Manual sync (imports listings + creates deals)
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
  empire_flippers_client.rb    # HTTP client for EF Public Listings API
  listings_import_service.rb   # API -> Postgres
  hubspot_client.rb            # HubSpot Deals API wrapper
  hubspot_deal_sync_service.rb # Postgres -> HubSpot deals (with dedup)
  google_oauth_client_factory.rb
  google_sheets_client.rb
  google_sheet_export_service.rb
app/jobs/
  sync_all_job.rb              # Orchestrator: import + sync, runs daily
```

## Deal Properties

| Property | Value |
|----------|-------|
| Deal Name | "Listing #{listing_number}" |
| Amount | listing_price |
| Close Date | 30 days from sync time |
| Description | listing summary |
