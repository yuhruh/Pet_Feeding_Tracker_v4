module HouseholdsHelper
  # "Rita's cats" ("dogs", "pets", from its pets' species), in the reader's language,
  # unless the owner named the household.
  def household_name(household)
    household.name.presence ||
      t("households.default_name", owner: household.owner.username.split(" ").map(&:capitalize).join(" "), **household_pet_words(household))
  end

  # { pet: "dog", pets: "dogs", Pet: "Dog" } for the household's pets (Pet.kind_of),
  # worked out once per household per page.
  def household_pet_words(household)
    (@household_pet_words ||= {})[household.id] ||= Pet.words(Pet.kind_of(household.pets))
  end
end
