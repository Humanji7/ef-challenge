require "rails_helper"
require "ostruct"

RSpec.describe GoogleSheetExportService do
  let(:oauth_factory) { instance_double(GoogleOauthClientFactory) }
  let(:sheets_client_class) { class_double(GoogleSheetsClient) }
  let(:sheets_client) { instance_double(GoogleSheetsClient) }
  let(:export_record) { GoogleSheetExport.create!(refresh_token: "refresh-token-123") }

  subject(:service) do
    described_class.new(
      export_record: export_record,
      oauth_factory: oauth_factory,
      sheets_client_class: sheets_client_class
    )
  end

  before do
    Listing.create!(
      listing_number: 90001,
      ef_id: "test-uuid-001",
      listing_status: "For Sale",
      listing_price: 500000,
      summary: "A test listing"
    )

    allow(oauth_factory).to receive(:service_client).with(refresh_token: "refresh-token-123").and_return(:auth)
    allow(sheets_client_class).to receive(:new).with(authorization: :auth).and_return(sheets_client)
    allow(sheets_client).to receive(:clear_values)
    allow(sheets_client).to receive(:update_values)
  end

  it "creates the spreadsheet once and exports the header plus listing rows" do
    spreadsheet = OpenStruct.new(
      spreadsheet_id: "sheet-123",
      spreadsheet_url: "https://docs.google.com/spreadsheets/d/sheet-123/edit"
    )

    allow(sheets_client).to receive(:create_spreadsheet).and_return(spreadsheet)

    service.call

    expect(sheets_client).to have_received(:create_spreadsheet).once
    expect(sheets_client).to have_received(:clear_values).with("sheet-123")
    expect(sheets_client).to have_received(:update_values).with(
      "sheet-123",
      [
        ["Listing #", "Listing Price", "Summary"],
        [90001, 500000, "A test listing"]
      ]
    )
    expect(export_record.reload.spreadsheet_id).to eq("sheet-123")
  end

  it "reuses an existing spreadsheet id" do
    export_record.update!(spreadsheet_id: "existing-sheet-456")
    allow(sheets_client).to receive(:create_spreadsheet)

    service.call

    expect(sheets_client).not_to have_received(:create_spreadsheet)
    expect(sheets_client).to have_received(:clear_values).with("existing-sheet-456")
  end
end
