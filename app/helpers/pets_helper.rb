module PetsHelper
  PROFILE_ICON_PATHS = {
    back: "M10.5 19.5 3 12m0 0 7.5-7.5M3 12h18",
    chevron: "m8.25 4.5 7.5 7.5-7.5 7.5",
    edit: "m16.86 4.49 1.69-1.69a1.88 1.88 0 1 1 2.65 2.65L10.58 16.07a4.5 4.5 0 0 1-1.9 1.13L6 18l.8-2.69a4.5 4.5 0 0 1 1.13-1.9l8.93-8.92Zm0 0L19.5 7.13M18 14v4.75A2.25 2.25 0 0 1 15.75 21H5.25A2.25 2.25 0 0 1 3 18.75V8.25A2.25 2.25 0 0 1 5.25 6H10",
    trash: "m14.74 9-.35 9m-4.78 0L9.26 9m9.97-3.21c.34.05.68.11 1.02.17m-1.02-.17-1.07 13.88a2.25 2.25 0 0 1-2.24 2.08H8.08a2.25 2.25 0 0 1-2.24-2.08L4.77 5.79m14.46 0a48.1 48.1 0 0 0-3.48-.4m-12 .56c.34-.06.68-.11 1.02-.16m0 0a48.1 48.1 0 0 1 3.48-.4m7.5 0v-.92c0-1.18-.91-2.16-2.09-2.2a52 52 0 0 0-3.32 0c-1.18.04-2.09 1.02-2.09 2.2v.92m7.5 0a48.7 48.7 0 0 0-7.5 0",
    vet: "M21 8.25c0-2.49-2.1-4.5-4.69-4.5-1.93 0-3.6 1.13-4.31 2.73-.72-1.6-2.38-2.73-4.31-2.73C5.1 3.75 3 5.77 3 8.25c0 7.22 9 12 9 12s9-4.78 9-12Z",
    meds: "M9.75 3.1v5.72a2.25 2.25 0 0 1-.66 1.59L5 14.5m4.75-11.4a24.3 24.3 0 0 1 4.5 0m0 0v5.72c0 .6.24 1.17.66 1.59l4.89 4.89m-5.55-12.2c.25.02.5.05.75.08M19.8 15.3l-1.57.39A9.07 9.07 0 0 1 12 15a9.07 9.07 0 0 0-6.23-.69L5 14.5m14.8.8 1.4 1.4c1.23 1.23.65 3.32-1.07 3.61A48.3 48.3 0 0 1 12 21c-2.77 0-5.49-.24-8.14-.69-1.71-.29-2.3-2.38-1.06-3.61L5 14.5",
    price: "M9.57 3H5.25A2.25 2.25 0 0 0 3 5.25v4.32c0 .6.24 1.17.66 1.59l9.58 9.58c.7.7 1.78.87 2.61.33a18.1 18.1 0 0 0 5.22-5.22c.54-.83.37-1.91-.33-2.61L11.16 3.66A2.25 2.25 0 0 0 9.57 3ZM6 6h.01v.01H6V6Z"
  }.freeze

  # Outline icon for the cat profile page (stroke follows the text color).
  def profile_icon(name, css = "w-5 h-5")
    tag.svg(class: "#{css} shrink-0", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
            "stroke-width": "1.6", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true") do
      tag.path(d: PROFILE_ICON_PATHS.fetch(name))
    end
  end

  # "cat", "dog" or "pet": what the signed-in person's own pets are called (the menu,
  # the cats list), from their species.
  def my_pets_kind
    @my_pets_kind ||= Current.user ? Pet.kind_of(Current.user.owned_pets) : "pet"
  end

  # "Dec 18", with the year only when it's so far off that the day alone could mean another year.
  def weighing_date(date)
    (date - Date.current).abs < 300 ? l(date, format: :short) : l(date, format: :long)
  end

  # "3.8 kg" (localized), nil without a weight.
  def pet_weight(pet)
    return if pet.weight.blank?

    t("pets.show.weight_kg", weight: number_with_precision(pet.weight, precision: 2, strip_insignificant_zeros: true))
  end

  # One line for the cats list: "♂️ Male · Mixed · 3 y 7 m · 3.8 kg", leaving out what's unknown.
  def pet_summary(pet)
    [ pet.gender.presence, pet.breed.presence, pet_age(pet.birthday), pet_weight(pet) ].compact.join(" · ")
  end

  # "3 y 7 m" (localized); nil when the birthday is unknown or in the future.
  def pet_age(birthday, today = Date.current)
    return if birthday.blank?

    birthday = birthday.to_date
    return if birthday > today

    months = (today.year * 12 + today.month) - (birthday.year * 12 + birthday.month)
    months -= 1 if today.day < birthday.day
    years, months = months.divmod(12)
    if years.zero?
      t("pets.show.age_months", months: months)
    else
      t("pets.show.age_years_months", years: years, months: months)
    end
  end
end
