require "rails_helper"

RSpec.describe EmpireFlippersClient do
  let(:fixture) { File.read(Rails.root.join("spec/fixtures/ef_listings.json")) }

  it "fetches and parses listings from the API" do
    stub_request(:get, EmpireFlippersClient::API_URL)
      .to_return(status: 200, body: fixture, headers: { "Content-Type" => "application/json" })

    listings = described_class.new.fetch_listings

    expect(listings.size).to eq(3)
    expect(listings.first["listing_number"]).to eq(90001)
    expect(listings.first["listing_status"]).to eq("For Sale")
  end

  it "raises on API error" do
    stub_request(:get, EmpireFlippersClient::API_URL)
      .to_return(status: 500, body: "Internal Server Error")

    expect { described_class.new.fetch_listings }.to raise_error(/Empire Flippers API error/)
  end
end
