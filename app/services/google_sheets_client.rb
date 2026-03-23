require "google/apis/sheets_v4"

class GoogleSheetsClient
  APPLICATION_NAME = "EF Challenge".freeze
  DEFAULT_SPREADSHEET_TITLE = "Empire Flippers Listings".freeze
  SHEET_NAME = "Listings".freeze

  def initialize(authorization:)
    @service = Google::Apis::SheetsV4::SheetsService.new
    @service.client_options.application_name = APPLICATION_NAME
    @service.authorization = authorization
  end

  def create_spreadsheet(title: DEFAULT_SPREADSHEET_TITLE)
    spreadsheet = Google::Apis::SheetsV4::Spreadsheet.new(
      properties: Google::Apis::SheetsV4::SpreadsheetProperties.new(title: title),
      sheets: [
        Google::Apis::SheetsV4::Sheet.new(
          properties: Google::Apis::SheetsV4::SheetProperties.new(title: SHEET_NAME)
        )
      ]
    )

    @service.create_spreadsheet(spreadsheet)
  end

  def clear_values(spreadsheet_id, range: "#{SHEET_NAME}!A:C")
    request = Google::Apis::SheetsV4::ClearValuesRequest.new
    @service.clear_values(spreadsheet_id, range, request)
  end

  def update_values(spreadsheet_id, values, range: "#{SHEET_NAME}!A1")
    body = Google::Apis::SheetsV4::ValueRange.new(values: values)

    @service.update_spreadsheet_value(
      spreadsheet_id,
      range,
      body,
      value_input_option: "RAW"
    )
  end
end
