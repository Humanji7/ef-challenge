require "rails_helper"

RSpec.describe SyncAllJob do
  it "calls import service then deal sync service" do
    import_service = instance_double(ListingsImportService)
    hubspot_service = instance_double(HubspotDealSyncService)
    sheets_service = instance_double(GoogleSheetExportService)

    allow(ListingsImportService).to receive(:new).and_return(import_service)
    allow(HubspotDealSyncService).to receive(:new).and_return(hubspot_service)
    allow(GoogleSheetExportService).to receive(:new).and_return(sheets_service)
    allow(import_service).to receive(:call)
    allow(hubspot_service).to receive(:call)
    allow(sheets_service).to receive(:call)

    described_class.new.perform

    expect(import_service).to have_received(:call).ordered
    expect(hubspot_service).to have_received(:call).ordered
    expect(sheets_service).to have_received(:call).ordered
  end
end
