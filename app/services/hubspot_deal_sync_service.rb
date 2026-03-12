class HubspotDealSyncService
  def initialize(hubspot_client: HubspotClient.new)
    @hubspot = hubspot_client
  end

  def call
    listings = Listing.for_sale.without_deal
    Rails.logger.info "Syncing #{listings.count} listings to HubSpot"

    listings.find_each do |listing|
      sync_listing(listing)
    end

    Rails.logger.info "HubSpot sync complete"
  end

  private

  def sync_listing(listing)
    deal_name = "Listing ##{listing.listing_number}"

    # Check if deal already exists in HubSpot (fallback dedup)
    existing = @hubspot.search_deal_by_name(deal_name)
    if existing && existing.properties["dealname"] == deal_name
      listing.update!(hubspot_deal_id: existing.id)
      Rails.logger.info "Found existing deal for #{deal_name} (#{existing.id})"
      return
    end

    # Create new deal
    properties = {
      "dealname" => deal_name,
      "amount" => listing.listing_price.to_s,
      "closedate" => (30.days.from_now.to_f * 1000).to_i.to_s,
      "description" => listing.summary
    }

    result = @hubspot.create_deal(properties)
    listing.update!(hubspot_deal_id: result.id)
    Rails.logger.info "Created deal for #{deal_name} (#{result.id})"
  rescue Hubspot::Crm::Deals::ApiError => e
    Rails.logger.error "HubSpot API error syncing #{deal_name}: #{e.message}"
  end
end
