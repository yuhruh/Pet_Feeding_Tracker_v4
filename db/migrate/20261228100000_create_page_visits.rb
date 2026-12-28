# Visits to the public pages by people who aren't signed in, for the admin's Stats page.
# No IP address and no account: visitor_hash counts one visitor once a day (PageVisit).
class CreatePageVisits < ActiveRecord::Migration[8.1]
  def change
    create_table :page_visits do |t|
      t.date :visited_on, null: false
      t.string :page, null: false
      t.string :visitor_hash, null: false
      t.string :source
      t.string :country_code
      t.datetime :created_at, null: false
    end
    add_index :page_visits, %i[visited_on visitor_hash page], unique: true
  end
end
