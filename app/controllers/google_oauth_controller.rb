class GoogleOauthController < ApplicationController
  def start
    client = oauth_factory.authorization_client
    state = SecureRandom.hex(24)
    session[:google_oauth_state] = state

    redirect_to client.authorization_uri(
      access_type: "offline",
      include_granted_scopes: "true",
      prompt: "consent",
      state: state
    ).to_s, allow_other_host: true
  end

  def callback
    if params[:error].present?
      render plain: "Google OAuth failed: #{params[:error]}", status: :unprocessable_entity
      return
    end

    unless valid_state?
      render plain: "Google OAuth failed: invalid state", status: :unprocessable_entity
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
    Rails.logger.error("Google OAuth callback failed (#{e.class})")
    render plain: "Google OAuth failed. Please retry authorization.", status: :unprocessable_entity
  end

  private

  def oauth_factory
    @oauth_factory ||= GoogleOauthClientFactory.new
  end

  def valid_state?
    expected_state = session.delete(:google_oauth_state).to_s
    provided_state = params[:state].to_s

    expected_state.present? &&
      provided_state.present? &&
      ActiveSupport::SecurityUtils.secure_compare(expected_state, provided_state)
  end
end
