class ListingsImportService
  def initialize(client: EmpireFlippersClient.new)
    @client = client
  end

  def call
    listings_data = @client.fetch_listings
    Rails.logger.info "EF API returned #{listings_data.size} listings"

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
    end

    Rails.logger.info "Import complete. Total listings in DB: #{Listing.count}"
  end
end
