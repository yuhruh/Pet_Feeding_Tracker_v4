require "application_system_test_case"

class CopyMealDescriptionTest < ApplicationSystemTestCase
  DESCRIPTION = "ic-501 貓用極致濃湯肉塊餐包 - 鮪魚+雞肉+干貝 x2"

  setup do
    @pet = pets(:one)
    @meal = @pet.trackers.create!(food_type: "wet", brand: "ciao", description: DESCRIPTION,
                                  date: Date.current, feed_time: "08:49", amount: 60)
    sign_in_as(users(:one))
    visit pet_trackers_url(@pet, locale: :en)
  end

  def row = find("##{ActionView::RecordIdentifier.dom_id(@meal)}")

  test "the copy button copies the whole description and stays on the list" do
    # Record what is written instead of asking headless Chrome for clipboard permission.
    page.execute_script(<<~JS)
      window.copied = null
      Object.defineProperty(navigator, "clipboard", { configurable: true,
        value: { writeText: (text) => { window.copied = text; return Promise.resolve() } } })
    JS

    row.assert_no_text "Copied"
    row.click_on "Copy description"

    row.assert_text "Copied"
    assert_equal DESCRIPTION, page.evaluate_script("window.copied")
    assert_current_path pet_trackers_path(@pet, locale: :en)
    row.assert_no_text "Copied", wait: 4 # the note goes away after two seconds
  end

  test "the rest of the row still opens the meal" do
    row.click # lands on the description, which the stretched brand link covers
    assert_current_path edit_pet_tracker_path(@pet, @meal, locale: :en), ignore_query: true
  end
end
