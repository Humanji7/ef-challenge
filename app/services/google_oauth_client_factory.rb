require "json"
require "signet/oauth_2/client"

class GoogleOauthClientFactory
  SHEETS_SCOPE = "https://www.googleapis.com/auth/spreadsheets".freeze

  def initialize(
    credentials_path: ENV.fetch("GOOGLE_OAUTH_CLIENT_JSON_PATH"),
    redirect_uri: ENV.fetch("GOOGLE_OAUTH_REDIRECT_URI")
  )
    @credentials_path = credentials_path
    @redirect_uri = redirect_uri
  end

  def authorization_client
    build_client
  end

  def service_client(refresh_token:)
    build_client(refresh_token: refresh_token).tap do |client|
      client.fetch_access_token!
    end
  end

  private

  def build_client(refresh_token: nil)
    Signet::OAuth2::Client.new(
      authorization_uri: oauth_config.fetch("auth_uri"),
      token_credential_uri: oauth_config.fetch("token_uri"),
      client_id: oauth_config.fetch("client_id"),
      client_secret: oauth_config.fetch("client_secret"),
      redirect_uri: @redirect_uri,
      scope: SHEETS_SCOPE,
      refresh_token: refresh_token
    )
  end

  def oauth_config
    @oauth_config ||= begin
      raw_config = JSON.parse(File.read(@credentials_path))
      raw_config["web"] || raw_config["installed"] || {}
    end
  end
end
