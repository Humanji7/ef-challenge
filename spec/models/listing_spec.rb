require "rails_helper"

RSpec.describe Listing, type: :model do
  it "validates presence of listing_number" do
    listing = Listing.new(ef_id: "abc")
    expect(listing).not_to be_valid
    expect(listing.errors[:listing_number]).to include("can't be blank")
  end

  it "validates uniqueness of listing_number" do
    Listing.create!(listing_number: 1, ef_id: "a", listing_status: "For Sale")
    dup = Listing.new(listing_number: 1, ef_id: "b")
    expect(dup).not_to be_valid
  end

  describe ".for_sale" do
    it "returns only For Sale listings" do
      sale = Listing.create!(listing_number: 1, ef_id: "a", listing_status: "For Sale")
      Listing.create!(listing_number: 2, ef_id: "b", listing_status: "Sold")

      expect(Listing.for_sale).to eq([sale])
    end
  end

  describe ".without_deal" do
    it "returns listings without hubspot_deal_id" do
      no_deal = Listing.create!(listing_number: 1, ef_id: "a", listing_status: "For Sale")
      Listing.create!(listing_number: 2, ef_id: "b", listing_status: "For Sale", hubspot_deal_id: "123")

      expect(Listing.without_deal).to eq([no_deal])
    end
  end
end
