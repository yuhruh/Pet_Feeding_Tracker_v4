# A finished bag can be archived instead of deleted: it keeps its name and its
# feedings, leaves the storage page's cards, and can be bought again later.
class AddArchivedAtToDryFoods < ActiveRecord::Migration[8.1]
  def change
    add_column :dry_foods, :archived_at, :datetime
  end
end
