class ChangeListingPriceToDecimal < ActiveRecord::Migration[8.1]
  def change
    change_column :listings, :listing_price, :decimal, precision: 15, scale: 2
    change_column :listings, :average_monthly_net_profit, :decimal, precision: 15, scale: 2
    change_column :listings, :average_monthly_gross_revenue, :decimal, precision: 15, scale: 2
  end
end
