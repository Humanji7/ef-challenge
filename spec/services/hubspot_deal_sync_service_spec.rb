require "rails_helper"
require "ostruct"

RSpec.describe HubspotDealSyncService do
  let(:mock_hubspot) { instance_double(HubspotClient) }
  let(:service) { described_class.new(hubspot_client: mock_hubspot) }

  let!(:for_sale_listing) do
    Listing.create!(
      listing_number: 90001,
      ef_id: "test-uuid-001",
      listing_status: "For Sale",
      listing_price: 500000,
      summary: "A test listing"
    )
  end

  let!(:sold_listing) do
    Listing.create!(
      listing_number: 90002,
      ef_id: "test-uuid-002",
      listing_status: "Sold",
      listing_price: 250000,
      summary: "A sold listing"
    )
  end

  let!(:already_synced) do
    Listing.create!(
      listing_number: 90003,
      ef_id: "test-uuid-003",
      listing_status: "For Sale",
      listing_price: 100000,
      summary: "Already synced",
      hubspot_deal_id: "existing-deal-123"
    )
  end

  it "creates a deal only for For Sale listings without a deal" do
    deal_result = OpenStruct.new(id: "new-deal-456")

    allow(mock_hubspot).to receive(:search_deal_by_name).and_return(nil)
    allow(mock_hubspot).to receive(:create_deal).and_return(deal_result)

    service.call

    expect(mock_hubspot).to have_received(:create_deal).once
    expect(mock_hubspot).to have_received(:create_deal).with(hash_including(
      "dealname" => "Listing #90001",
      "amount" => "500000.0",
      "description" => "A test listing"
    ))

    expect(for_sale_listing.reload.hubspot_deal_id).to eq("new-deal-456")
  end

  it "does not create a duplicate if deal already exists in HubSpot" do
    existing_deal = OpenStruct.new(id: "found-deal-789", properties: { "dealname" => "Listing #90001" })

    allow(mock_hubspot).to receive(:search_deal_by_name)
      .with("Listing #90001")
      .and_return(existing_deal)
    allow(mock_hubspot).to receive(:create_deal)

    service.call

    expect(mock_hubspot).not_to have_received(:create_deal)
    expect(for_sale_listing.reload.hubspot_deal_id).to eq("found-deal-789")
  end
end
