require "test_helper"

class PetsHelperTest < ActionView::TestCase
  test "pet_age counts whole months since the birthday" do
    today = Date.new(2026, 12, 13)
    assert_equal "3 y 7 m", pet_age(Time.zone.parse("2023-04-21 08:00"), today)
    assert_equal "3 y 8 m", pet_age(Date.new(2023, 4, 13), today)
    assert_equal "1 y 0 m", pet_age(Date.new(2025, 12, 13), today)
  end

  test "pet_age shows only months for a kitten under one" do
    assert_equal "5 m", pet_age(Date.new(2026, 7, 1), Date.new(2026, 12, 13))
    assert_equal "0 m", pet_age(Date.new(2026, 12, 1), Date.new(2026, 12, 13))
  end

  test "pet_age is nil without a birthday or for a future one" do
    assert_nil pet_age(nil)
    assert_nil pet_age(Date.new(2027, 1, 1), Date.new(2026, 12, 13))
  end

  test "pet_summary joins what is known and skips the rest" do
    travel_to Date.new(2026, 12, 13) do
      pet = Pet.new(petname: "Aji", gender: "♂️ Male", breed: "Mixed", birthday: Date.new(2023, 4, 21), weight: 3.8)
      assert_equal "♂️ Male · Mixed · 3 y 7 m · 3.8 kg", pet_summary(pet)
      assert_equal "♂️ Male", pet_summary(Pet.new(petname: "Kuro", gender: "♂️ Male"))
    end
  end

  test "pet_age is translated" do
    I18n.with_locale(:"zh-TW") { assert_equal "3 歲 7 個月", pet_age(Date.new(2023, 4, 21), Date.new(2026, 12, 13)) }
    I18n.with_locale(:ja) { assert_equal "3歳7か月", pet_age(Date.new(2023, 4, 21), Date.new(2026, 12, 13)) }
  end
end
