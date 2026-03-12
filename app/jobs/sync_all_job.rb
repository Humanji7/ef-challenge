class SyncAllJob
  include Sidekiq::Job

  def perform
    Rails.logger.info "=== Starting full sync ==="

    ListingsImportService.new.call
    HubspotDealSyncService.new.call

    Rails.logger.info "=== Full sync complete ==="
  end
end
