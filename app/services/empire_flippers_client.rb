class EmpireFlippersClient
  API_URL = "https://api.empireflippers.com/api/v1/listings/list".freeze
  DEFAULT_LIMIT = 100
  DEFAULT_LISTING_STATUS = "For Sale".freeze

  def fetch_listings
    listings = []
    page = 1
    total_pages = 1

    while page <= total_pages
      response = HTTParty.get(
        API_URL,
        query: {
          page: page,
          limit: DEFAULT_LIMIT,
          listing_status: DEFAULT_LISTING_STATUS
        },
        timeout: 30
      )

      unless response.success?
        raise "Empire Flippers API error on page #{page}: #{response.code} — #{response.message}"
      end

      data = response.parsed_response.fetch("data", {})
      listings.concat(data.fetch("listings", []))
      total_pages = data.fetch("pages", page).to_i
      page += 1
    end

    listings
  end
end
