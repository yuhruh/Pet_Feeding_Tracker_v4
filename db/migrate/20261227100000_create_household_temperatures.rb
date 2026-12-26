# The outdoor high and low of each day on the Trackers chart. Cities and their
# temperatures are shared by every household there; household_cities says which city
# a household uses from which day (starts_on nil: its first city, for all earlier days).
class CreateHouseholdTemperatures < ActiveRecord::Migration[8.1]
  def change
    create_table :cities do |t|
      t.string :key
      t.string :name, null: false
      t.string :region
      t.string :country_code
      t.decimal :latitude, precision: 7, scale: 4, null: false
      t.decimal :longitude, precision: 7, scale: 4, null: false
      t.string :time_zone, null: false
      t.date :filled_from
      t.datetime :refreshed_at
      t.timestamps
      t.index %i[latitude longitude name], unique: true
    end

    create_table :city_temperatures do |t|
      t.references :city, null: false, foreign_key: true, index: false
      t.date :date, null: false
      t.decimal :high, precision: 4, scale: 1, null: false
      t.decimal :low, precision: 4, scale: 1, null: false
      t.boolean :settled, null: false, default: false
      t.timestamps
      t.index %i[city_id date], unique: true
    end

    create_table :household_cities do |t|
      t.references :household, null: false, foreign_key: true
      t.references :city, null: false, foreign_key: true
      t.date :starts_on
      t.boolean :notice_hidden, null: false, default: false
      t.timestamps
    end

    add_column :households, :temperature_unit, :string
    add_column :households, :temperature_invite_hidden, :boolean, null: false, default: false
  end
end
