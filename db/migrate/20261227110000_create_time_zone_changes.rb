# Each time a household's clock moved to another time zone (a trip, or a choice in My
# household), kept so it can be undone for a day. message_locale keeps the owner's
# reminder language, which used to follow the time zone.
class CreateTimeZoneChanges < ActiveRecord::Migration[8.1]
  def change
    create_table :time_zone_changes do |t|
      t.references :household, null: false, foreign_key: true
      t.references :household_city, foreign_key: true
      t.string :from_zone
      t.string :to_zone, null: false
      t.boolean :notice_hidden, null: false, default: false
      t.timestamps
    end

    add_column :users, :message_locale, :string
  end
end
