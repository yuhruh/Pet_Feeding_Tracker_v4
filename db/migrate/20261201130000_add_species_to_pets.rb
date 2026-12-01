# Cat or dog, chosen on the pet form; the monthly price check searches that
# species' food. Every pet so far is a cat.
class AddSpeciesToPets < ActiveRecord::Migration[8.1]
  def change
    add_column :pets, :species, :string, default: "cat", null: false
  end
end
