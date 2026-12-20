require "application_system_test_case"

# On a phone or tablet, the household page's rows and a spot's own page stay inside
# their lists and the page doesn't scroll sideways.
class HouseholdPageLayoutTest < ApplicationSystemTestCase
  LOCALE = I18n.default_locale

  setup do
    @owner = users(:one)
    @household = households(:one)
    @household.care_spots.create!(kind: :litter_box, name: "Upstairs box")
    @household.care_spots.create!(kind: :water_fountain, name: "Study Room")
  end

  teardown { page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride") }

  def screen(width)
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: 800, deviceScaleFactor: 2, mobile: true)
  end

  test "care spot rows and the forms fit on small screens" do
    sign_in_as(@owner)
    spot = @household.care_spots.find_by!(name: "Study Room")
    [ 320, 375, 600, 800 ].each do |width|
      screen(width)
      { household_url(locale: LOCALE) => "#household", edit_household_care_spot_url(spot, locale: LOCALE) => "#care_spot_form" }.each do |url, box|
        visit url
        outside = page.evaluate_script(<<~JS)
          (() => {
            const box = document.querySelector("#{box}").getBoundingClientRect();
            return [...document.querySelectorAll("#{box} *")]
              .filter((el) => el.getBoundingClientRect().width > 0 && el.getBoundingClientRect().right > box.right + 0.5)
              .map((el) => el.outerHTML.slice(0, 80));
          })()
        JS
        assert_empty outside, "#{url} at #{width}px"
        assert_equal width, page.evaluate_script("document.documentElement.scrollWidth"), "no sideways scrolling on #{url} at #{width}px"
      end
    end
  end
end
