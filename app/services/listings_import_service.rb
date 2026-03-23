class ListingsImportService
  def initialize(client: EmpireFlippersClient.new, hubspot_client: nil)
    @client = client
    @hubspot_client = hubspot_client
  end

  def call
    listings_data = @client.fetch_listings
    Rails.logger.info "EF API returned #{listings_data.size} listings"
    raise "Empire Flippers API returned an empty snapshot; aborting destructive sync" if listings_data.empty? && Listing.exists?

    current_ef_ids = listings_data.map { |data| data["id"] }
    stale_scope = Listing.where.not(ef_id: current_ef_ids)

    archive_stale_hubspot_deals!(stale_scope.where.not(hubspot_deal_id: nil))

    Listing.transaction do
      listings_data.each do |data|
        listing = Listing.find_or_initialize_by(ef_id: data["id"])
        listing.assign_attributes(
          listing_number: data["listing_number"],
          public_title: data["public_title"],
          listing_price: data["listing_price"],
          listing_status: data["listing_status"],
          summary: data["summary"],
          country: data["country"],
          average_monthly_net_profit: data["average_monthly_net_profit"],
          average_monthly_gross_revenue: data["average_monthly_gross_revenue"]
        )
        listing.save!
      end

      stale_scope.delete_all
    end

    Rails.logger.info "Import complete. Total listings in DB: #{Listing.count}"
  end

  private

  def archive_stale_hubspot_deals!(stale_listings)
    stale_listings.find_each do |listing|
      hubspot_client.archive_deal(listing.hubspot_deal_id)
      Rails.logger.info "Archived stale HubSpot deal #{listing.hubspot_deal_id} for listing #{listing.listing_number}"
    end
  end

  def hubspot_client
    @hubspot_client ||= HubspotClient.new
  end
end
