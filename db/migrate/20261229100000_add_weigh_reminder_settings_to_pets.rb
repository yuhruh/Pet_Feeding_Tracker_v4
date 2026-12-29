# How often the owner is reminded to weigh this pet, and whether at all. Every pet
# starts as before: every 14 days.
class AddWeighReminderSettingsToPets < ActiveRecord::Migration[8.1]
  def change
    add_column :pets, :weigh_every_days, :integer, null: false, default: 14
    add_column :pets, :weigh_reminders, :boolean, null: false, default: true
  end
end
