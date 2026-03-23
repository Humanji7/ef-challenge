class HubspotClient
  def initialize(access_token: ENV.fetch("HUBSPOT_ACCESS_TOKEN"))
    @client = ::Hubspot::Client.new(access_token: access_token)
  end

  def create_deal(properties)
    @client.crm.deals.basic_api.create(
      simple_public_object_input_for_create: { properties: properties }
    )
  end

  def archive_deal(deal_id)
    @client.crm.deals.basic_api.archive(deal_id)
  end

  def search_deal_by_name(deal_name)
    request = {
      filter_groups: [
        {
          filters: [
            { property_name: "dealname", operator: "EQ", value: deal_name }
          ]
        }
      ]
    }

    result = @client.crm.deals.search_api.do_search(public_object_search_request: request)
    result.results.first
  end
end
