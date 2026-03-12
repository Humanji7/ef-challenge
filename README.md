# Empire Flippers Challenge

Rails app that syncs Empire Flippers marketplace listings to HubSpot deals.

## How it works

1. Fetches public listings from the Empire Flippers API
2. Stores listing data in PostgreSQL
3. Creates HubSpot Deal objects for all "For Sale" listings
4. Runs daily via Sidekiq + sidekiq-scheduler
5. Deduplication: tracks `hubspot_deal_id` locally + verifies via HubSpot search API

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
