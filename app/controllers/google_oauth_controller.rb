class GoogleOauthController < ApplicationController
  def start
    client = oauth_factory.authorization_client

    redirect_to client.authorization_uri(
      access_type: "offline",
      include_granted_scopes: "true",
      prompt: "consent"
    ).to_s, allow_other_host: true
  end

  def callback
    if params[:error].present?
      render plain: "Google OAuth failed: #{params[:error]}", status: :unprocessable_entity
      return
    end

    client = oauth_factory.authorization_client
    client.code = params.require(:code)

    token_data = client.fetch_access_token!
    export = GoogleSheetExport.current
    refresh_token = token_data["refresh_token"].presence || export.refresh_token

    if refresh_token.blank?
      render plain: "Google OAuth did not return a refresh token. Re-run auth with consent.", status: :unprocessable_entity
      return
    end

    export.update!(refresh_token: refresh_token)

    render plain: "Google Sheets authorization saved. You can close this tab and run the sync job."
  rescue StandardError => e
    render plain: "Google OAuth failed: #{e.message}", status: :unprocessable_entity
  end

  private

  def oauth_factory
    @oauth_factory ||= GoogleOauthClientFactory.new
  end
end
