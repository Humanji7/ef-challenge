require "rails_helper"

RSpec.describe EmpireFlippersClient do
  let(:fixture) { File.read(Rails.root.join("spec/fixtures/ef_listings.json")) }

  it "fetches and parses listings from the API" do
    stub_request(:get, EmpireFlippersClient::API_URL)
      .with(query: {
        page: "1",
        limit: EmpireFlippersClient::DEFAULT_LIMIT.to_s,
        listing_status: EmpireFlippersClient::DEFAULT_LISTING_STATUS
      })
      .to_return(status: 200, body: fixture, headers: { "Content-Type" => "application/json" })

    listings = described_class.new.fetch_listings

    expect(listings.size).to eq(3)
    expect(listings.first["listing_number"]).to eq(90001)
    expect(listings.first["listing_status"]).to eq("For Sale")
  end

  it "fetches all pages from the API" do
    page_1 = {
      data: {
        listings: [
          { id: "page-1-a", listing_number: 1, listing_status: "For Sale" },
          { id: "page-1-b", listing_number: 2, listing_status: "Sold" }
        ],
        count: 3,
        pages: 2,
        page: 1,
        limit: 2
      },
      errors: []
    }.to_json

    page_2 = {
      data: {
        listings: [
          { id: "page-2-a", listing_number: 3, listing_status: "For Sale" }
        ],
        count: 3,
        pages: 2,
        page: 2,
        limit: 2
      },
      errors: []
    }.to_json

    stub_request(:get, EmpireFlippersClient::API_URL)
      .with(query: {
        page: "1",
        limit: EmpireFlippersClient::DEFAULT_LIMIT.to_s,
        listing_status: EmpireFlippersClient::DEFAULT_LISTING_STATUS
      })
      .to_return(status: 200, body: page_1, headers: { "Content-Type" => "application/json" })

    stub_request(:get, EmpireFlippersClient::API_URL)
      .with(query: {
        page: "2",
        limit: EmpireFlippersClient::DEFAULT_LIMIT.to_s,
        listing_status: EmpireFlippersClient::DEFAULT_LISTING_STATUS
      })
      .to_return(status: 200, body: page_2, headers: { "Content-Type" => "application/json" })

    listings = described_class.new.fetch_listings

    expect(listings.map { |listing| listing["listing_number"] }).to eq([1, 2, 3])
  end

  it "raises on API error" do
    stub_request(:get, EmpireFlippersClient::API_URL)
      .with(query: {
        page: "1",
        limit: EmpireFlippersClient::DEFAULT_LIMIT.to_s,
        listing_status: EmpireFlippersClient::DEFAULT_LISTING_STATUS
      })
      .to_return(status: 500, body: "Internal Server Error")

    expect { described_class.new.fetch_listings }.to raise_error(/Empire Flippers API error on page 1/)
  end
end
