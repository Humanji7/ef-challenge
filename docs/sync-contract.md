# Sync Contract

This document captures the business contract and implementation guardrails for the Empire Flippers sync flow.
It exists to prevent the app from drifting away from the challenge requirements.

## Scope We Must Preserve

The app is not a historical archive of every Empire Flippers listing that has ever existed.
The app is a sync pipeline for the current public marketplace inventory that is actively `For Sale`.

That means:

1. PostgreSQL should represent the current `For Sale` snapshot.
2. HubSpot should represent the same current `For Sale` snapshot.
3. Google Sheets should represent the same current `For Sale` snapshot.
4. All three layers should converge to the same listing count after a successful sync.

## Source Of Truth

The source of truth is the live Empire Flippers API response for:

```text
GET /api/v1/listings/list?listing_status=For+Sale
```

Important implications:

1. We must explicitly request `listing_status=For Sale`.
2. We must paginate through all API pages.
3. We must not assume the API default page size returns the full dataset.
4. We must not treat the local database as more authoritative than the live API.

## Local Data Contract

`listings` is a snapshot table, not a historical ledger.

That means:

1. Records returned by the current API snapshot should exist locally.
2. Records missing from the current API snapshot should be removed locally.
3. Import must remain idempotent.
4. `Listing.count` should match the current EF `For Sale` count after sync.

## Downstream Contract

HubSpot and Google Sheets are downstream projections of the same local snapshot.

That means:

1. If Postgres is wrong, HubSpot and Google Sheets will also be wrong.
2. HubSpot sync should only need to work from current local rows.
3. Google Sheets export should write one row per current local listing.
4. A mismatch between HubSpot/Sheets and EF should first be investigated at the import layer.

## Known Failure Modes To Remember

### 1. Pagination drift

Symptom:
Local count is far below live EF count.

Typical cause:
Only page 1 of the API is being imported.

### 2. Status drift

Symptom:
Local count is much larger than the expected marketplace inventory.

Typical cause:
We imported all statuses instead of restricting to current `For Sale`.

### 3. Snapshot drift

Symptom:
Local count is slightly larger than live EF count.

Typical cause:
Upserts happen, but removed listings are never deleted locally.

### 4. Downstream symptom misdiagnosis

Symptom:
HubSpot or Google Sheet counts look wrong.

Typical cause:
The local database snapshot is wrong, but the downstream systems are behaving correctly against bad input.

## Non-Negotiable Invariants

Before considering the sync healthy, these should be true:

1. EF live `For Sale` count = local `Listing.count`
2. Local `Listing.count` = Google Sheet data row count
3. Local `Listing.for_sale.without_deal.count = 0`
4. Local `Listing.where.not(hubspot_deal_id: nil).count = Listing.count`

## Verification Commands

```bash
# Live EF current inventory count
bin/rails runner 'response = HTTParty.get(EmpireFlippersClient::API_URL, query: { listing_status: "For Sale", limit: 100 }, timeout: 30); puts response.parsed_response.fetch("data", {}).fetch("count")'

# Local snapshot count
bin/rails runner 'puts Listing.count'

# Local HubSpot-linked count
bin/rails runner 'puts Listing.where.not(hubspot_deal_id: nil).count'

# Local missing-HubSpot count
bin/rails runner 'puts Listing.for_sale.without_deal.count'

# Google Sheet export record (safe subset, no refresh token)
bin/rails runner 'export = GoogleSheetExport.current; pp export.attributes.slice("spreadsheet_id", "spreadsheet_url", "last_exported_at", "updated_at")'
```

## Change Safety Rules

Before changing sync code in the future:

1. Do not re-implement the whole pipeline unless the current design is proven unusable.
2. Preserve the distinction between source of truth and downstream projections.
3. Confirm whether a bug is upstream import, local persistence, HubSpot sync, or Google Sheets export.
4. Re-measure counts at every stage before editing logic.
5. Add or update tests for the exact failure mode being fixed.

## Current Implementation Pointers

1. EF client: `app/services/empire_flippers_client.rb`
2. Import snapshot logic: `app/services/listings_import_service.rb`
3. HubSpot sync: `app/services/hubspot_deal_sync_service.rb`
4. Google Sheets export: `app/services/google_sheet_export_service.rb`
5. Dashboard: `app/controllers/listings_controller.rb` and `app/views/listings/index.html.erb`
