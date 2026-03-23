class GoogleSheetExportService
  HEADER_ROW = ["Listing #", "Listing Price", "Summary"].freeze

  def initialize(
    export_record: GoogleSheetExport.current,
    oauth_factory: GoogleOauthClientFactory.new,
    sheets_client_class: GoogleSheetsClient
  )
    @export_record = export_record
    @oauth_factory = oauth_factory
    @sheets_client_class = sheets_client_class
  end

  def call
    raise "Google Sheets has not been authorized yet" unless @export_record.authorized?

    spreadsheet_id = ensure_spreadsheet!
    sheets_client.clear_values(spreadsheet_id)
    sheets_client.update_values(spreadsheet_id, export_rows)

    @export_record.update!(last_exported_at: Time.current)
  end

  private

  def sheets_client
    @sheets_client ||= @sheets_client_class.new(
      authorization: @oauth_factory.service_client(refresh_token: @export_record.refresh_token)
    )
  end

  def ensure_spreadsheet!
    return @export_record.spreadsheet_id if @export_record.spreadsheet_id.present?

    spreadsheet = sheets_client.create_spreadsheet
    @export_record.update!(
      spreadsheet_id: spreadsheet.spreadsheet_id,
      spreadsheet_url: spreadsheet.spreadsheet_url
    )

    spreadsheet.spreadsheet_id
  end

  def export_rows
    [HEADER_ROW] + Listing.order(:listing_number).pluck(:listing_number, :listing_price, :summary).map do |number, price, summary|
      [number, price, summary.to_s]
    end
  end
end
