require "rails_helper"

RSpec.describe ListingsImportService do
  let(:fixture_data) { JSON.parse(File.read(Rails.root.join("spec/fixtures/ef_listings.json"))) }
  let(:mock_client) { instance_double(EmpireFlippersClient) }

  before do
    allow(mock_client).to receive(:fetch_listings).and_return(fixture_data.dig("data", "listings"))
  end

  it "creates listings from API data" do
    expect {
      described_class.new(client: mock_client).call
    }.to change(Listing, :count).by(3)
  end

  it "updates existing listings instead of duplicating" do
    described_class.new(client: mock_client).call

    # Run again — should not create duplicates
    expect {
      described_class.new(client: mock_client).call
    }.not_to change(Listing, :count)
  end

  it "stores correct data" do
    described_class.new(client: mock_client).call

    listing = Listing.find_by(listing_number: 90001)
    expect(listing.listing_price).to eq(500000)
    expect(listing.listing_status).to eq("For Sale")
    expect(listing.ef_id).to eq("test-uuid-001")
  end
end
