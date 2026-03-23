class ListingsController < ApplicationController
  def index
    @current_listings_count = Listing.count
    @with_deal_count = Listing.where.not(hubspot_deal_id: nil).count
    @without_deal_count = Listing.where(hubspot_deal_id: nil).count
    @recently_updated_at = Listing.maximum(:updated_at)
    @google_sheet_export = GoogleSheetExport.current
    @listings = Listing.order(updated_at: :desc, listing_number: :desc).limit(100)
  end
end
