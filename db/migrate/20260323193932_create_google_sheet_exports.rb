class CreateGoogleSheetExports < ActiveRecord::Migration[8.1]
  def change
    create_table :google_sheet_exports do |t|
      t.string :spreadsheet_id
      t.string :spreadsheet_url
      t.text :refresh_token
      t.datetime :last_exported_at

      t.timestamps
    end

    add_index :google_sheet_exports, :spreadsheet_id, unique: true
  end
end
