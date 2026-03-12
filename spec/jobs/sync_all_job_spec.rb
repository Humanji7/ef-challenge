require "rails_helper"

RSpec.describe SyncAllJob do
  it "calls import service then deal sync service" do
    import_service = instance_double(ListingsImportService)
    sync_service = instance_double(HubspotDealSyncService)

    allow(ListingsImportService).to receive(:new).and_return(import_service)
    allow(HubspotDealSyncService).to receive(:new).and_return(sync_service)
    allow(import_service).to receive(:call)
    allow(sync_service).to receive(:call)

    described_class.new.perform

    expect(import_service).to have_received(:call).ordered
    expect(sync_service).to have_received(:call).ordered
  end
end
