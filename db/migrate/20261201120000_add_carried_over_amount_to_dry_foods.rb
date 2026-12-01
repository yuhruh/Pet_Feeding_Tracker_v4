# Food still in the old bag at restock, kept as stock on top of the new bag.
class AddCarriedOverAmountToDryFoods < ActiveRecord::Migration[8.1]
  def change
    add_column :dry_foods, :carried_over_amount, :decimal, default: 0, null: false
  end
end
