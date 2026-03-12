class CreateListings < ActiveRecord::Migration[8.1]
  def change
    create_table :listings do |t|
      t.integer :listing_number
      t.string :public_title
      t.integer :listing_price
      t.string :listing_status
      t.text :summary
      t.string :country
      t.integer :average_monthly_net_profit
      t.integer :average_monthly_gross_revenue
      t.string :ef_id
      t.string :hubspot_deal_id

      t.timestamps
    end
    add_index :listings, :listing_number, unique: true
    add_index :listings, :ef_id, unique: true
  end
end
