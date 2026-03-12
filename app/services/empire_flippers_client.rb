class EmpireFlippersClient
  API_URL = "https://api.empireflippers.com/api/v1/listings/list".freeze

  def fetch_listings
    response = HTTParty.get(API_URL, timeout: 30)

    unless response.success?
      raise "Empire Flippers API error: #{response.code} — #{response.message}"
    end

    response.parsed_response.dig("data", "listings") || []
  end
end
