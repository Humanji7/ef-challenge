require "rails_helper"

RSpec.describe GoogleOauthController, type: :controller do
  let(:oauth_factory) { instance_double(GoogleOauthClientFactory) }
  let(:client) { instance_double(Signet::OAuth2::Client) }
  let(:authorization_uri) { URI("https://accounts.google.com/o/oauth2/auth?existing=1") }

  before do
    allow(GoogleOauthClientFactory).to receive(:new).and_return(oauth_factory)
    allow(oauth_factory).to receive(:authorization_client).and_return(client)
  end

  describe "GET #start" do
    it "stores oauth state in the session and includes it in the redirect" do
      allow(client).to receive(:authorization_uri) do |params|
        URI("#{authorization_uri}&state=#{params[:state]}")
      end

      get :start

      expect(response).to redirect_to(/state=/)
      expect(session[:google_oauth_state]).to be_present
    end
  end

  describe "GET #callback" do
    it "rejects callbacks with a missing or mismatched state" do
      session[:google_oauth_state] = "expected-state"

      get :callback, params: { code: "code-123", state: "wrong-state" }

      expect(response).to have_http_status(422)
      expect(response.body).to include("invalid state")
    end

    it "stores the refresh token when the callback state matches" do
      export = GoogleSheetExport.current
      session[:google_oauth_state] = "expected-state"

      allow(client).to receive(:code=).with("code-123")
      allow(client).to receive(:fetch_access_token!).and_return("refresh_token" => "refresh-token-123")

      get :callback, params: { code: "code-123", state: "expected-state" }

      expect(response).to have_http_status(:ok)
      expect(export.reload.refresh_token).to eq("refresh-token-123")
      expect(session[:google_oauth_state]).to be_nil
    end

    it "does not expose the exception message when token exchange fails" do
      session[:google_oauth_state] = "expected-state"

      allow(client).to receive(:code=).with("code-123")
      allow(client).to receive(:fetch_access_token!).and_raise(StandardError, "sensitive upstream detail")

      get :callback, params: { code: "code-123", state: "expected-state" }

      expect(response).to have_http_status(422)
      expect(response.body).to eq("Google OAuth failed. Please retry authorization.")
    end
  end
end
