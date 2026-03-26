source "https://rubygems.org"

gem "rails", "~> 8.1.3"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "bootsnap", require: false
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Background jobs
gem "sidekiq"
gem "sidekiq-scheduler"

# HubSpot API
gem "hubspot-api-client"

# Google Sheets API
gem "google-apis-sheets_v4"
gem "googleauth"

# ENV management
gem "dotenv-rails"

# HTTP client for EF API
gem "httparty"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "rspec-rails"
  gem "webmock"
end

group :development do
  gem "web-console"
end
