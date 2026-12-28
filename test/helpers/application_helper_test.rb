require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "emoji_label draws a label's leading emoji as its picture" do
    label = Nokogiri::HTML.fragment(emoji_label("💧 Refilled"))
    assert_match "refill_icon", label.at("img")["src"]
    assert_equal "true", label.at("img")["aria-hidden"]
    assert_equal "Refilled", label.text.strip
  end

  test "emoji_label leaves a label without a picture as it is, and escapes the words" do
    assert_equal "♻️ Full change", emoji_label("♻️ Full change")
    assert_equal "Refilled", emoji_label("Refilled")
    assert_includes emoji_label("🧽 <b>Cleaned</b>"), "&lt;b&gt;"
  end

  test "🥫 is the wet food picture, 🩺 the pet health check picture and 📅 the calendar" do
    assert_match "wet_food_icon", emoji_icon("🥫")
    assert_match "pet_health_check_icon", emoji_icon("🩺")
    assert_match "calendar_icon", emoji_icon("📅")
  end

  test "the household page's emoji are pictures" do
    { "📏" => "unit_icon", "📋" => "view_change_records_icon", "⬇️" => "csv_download_icon", "🤝" => "handover_icon" }.each do |emoji, picture|
      assert_match picture, emoji_icon(emoji)
    end
  end

  test "the temperature and time zone emoji are pictures" do
    { "📍" => "location_pin_icon", "🌡️" => "thermometer_icon", "❄️" => "cool_icon", "☀️" => "warm_icon", "🕒" => "timezone_icon" }.each do |emoji, picture|
      assert_match picture, emoji_icon(emoji)
    end
  end
end
