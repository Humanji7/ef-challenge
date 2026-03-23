require "rails_helper"

RSpec.describe ListingsImportService do
  let(:fixture_data) { JSON.parse(File.read(Rails.root.join("spec/fixtures/ef_listings.json"))) }
  let(:mock_client) { instance_double(EmpireFlippersClient) }
  let(:mock_hubspot) { instance_double(HubspotClient, archive_deal: nil) }

  before do
    allow(mock_client).to receive(:fetch_listings).and_return(fixture_data.dig("data", "listings"))
  end

  it "creates listings from API data" do
    expect {
      described_class.new(client: mock_client, hubspot_client: mock_hubspot).call
    }.to change(Listing, :count).by(3)
  end

  it "updates existing listings instead of duplicating" do
    described_class.new(client: mock_client, hubspot_client: mock_hubspot).call

    expect {
      described_class.new(client: mock_client, hubspot_client: mock_hubspot).call
    }.not_to change(Listing, :count)
  end

  it "stores correct data" do
    described_class.new(client: mock_client, hubspot_client: mock_hubspot).call

    listing = Listing.find_by(listing_number: 90001)
    expect(listing.listing_price).to eq(500000)
    expect(listing.listing_status).to eq("For Sale")
    expect(listing.ef_id).to eq("test-uuid-001")
  end

  it "removes listings that are no longer in the current API snapshot" do
    stale_listing = Listing.create!(
      ef_id: "stale-uuid-001",
      listing_number: 99999,
      public_title: "Stale Listing",
      listing_price: 123_000,
      listing_status: "For Sale",
      summary: "No longer in the live snapshot",
      country: "US",
      average_monthly_net_profit: 1000,
      average_monthly_gross_revenue: 2000
    )

    described_class.new(client: mock_client, hubspot_client: mock_hubspot).call

    expect(Listing.exists?(stale_listing.id)).to be(false)
    expect(Listing.pluck(:ef_id)).to match_array(fixture_data.dig("data", "listings").map { |listing| listing["id"] })
  end

  it "archives a stale HubSpot deal before deleting the stale local row" do
    stale_listing = Listing.create!(
      ef_id: "stale-uuid-001",
      listing_number: 99999,
      public_title: "Stale Listing",
      listing_price: 123_000,
      listing_status: "For Sale",
      summary: "No longer in the live snapshot",
      country: "US",
      average_monthly_net_profit: 1000,
      average_monthly_gross_revenue: 2000,
      hubspot_deal_id: "deal-123"
    )

    described_class.new(client: mock_client, hubspot_client: mock_hubspot).call

    expect(mock_hubspot).to have_received(:archive_deal).with("deal-123")
    expect(Listing.exists?(stale_listing.id)).to be(false)
  end

  it "keeps the stale local row if archiving the HubSpot deal fails" do
    stale_listing = Listing.create!(
      ef_id: "stale-uuid-001",
      listing_number: 99999,
      public_title: "Stale Listing",
      listing_price: 123_000,
      listing_status: "For Sale",
      summary: "No longer in the live snapshot",
      country: "US",
      average_monthly_net_profit: 1000,
      average_monthly_gross_revenue: 2000,
      hubspot_deal_id: "deal-123"
    )

    allow(mock_hubspot).to receive(:archive_deal).with("deal-123").and_raise(StandardError, "archive failed")

    expect {
      described_class.new(client: mock_client, hubspot_client: mock_hubspot).call
    }.to raise_error(StandardError, "archive failed")

    expect(Listing.exists?(stale_listing.id)).to be(true)
  end

  it "aborts if the API unexpectedly returns an empty snapshot while local rows exist" do
    Listing.create!(
      ef_id: "existing-uuid-001",
      listing_number: 90001,
      public_title: "Existing Listing",
      listing_price: 500_000,
      listing_status: "For Sale",
      summary: "Should not be deleted by an empty payload",
      country: "US",
      average_monthly_net_profit: 1000,
      average_monthly_gross_revenue: 2000
    )

    allow(mock_client).to receive(:fetch_listings).and_return([])

    expect {
      described_class.new(client: mock_client, hubspot_client: mock_hubspot).call
    }.to raise_error("Empire Flippers API returned an empty snapshot; aborting destructive sync")

    expect(Listing.count).to eq(1)
  end
end
