class GoogleSheetExport < ApplicationRecord
  def self.current
    order(:id).first_or_create!
  end

  def authorized?
    refresh_token.present?
  end
end
