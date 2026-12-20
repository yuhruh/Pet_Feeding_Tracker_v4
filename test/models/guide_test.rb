require "test_helper"

class GuideTest < ActiveSupport::TestCase
  test "every feature section in every language has a place in a group and an emoji" do
    I18n.available_locales.each do |locale|
      ids = I18n.with_locale(locale) { I18n.t("doc_page.feature_sections").map { |section| section[:id] } }
      assert_empty ids - Guide::IDS, "#{locale}: add these to Guide::GROUPS"
      assert_empty Guide::IDS - ids - %w[user_account pet_manage dry_food trackers import], "#{locale}: missing sections"
    end
    assert_equal Guide::IDS.sort, Guide::EMOJI.keys.sort
  end

  test "a step's lead is split off, but not a time or a bracketed example" do
    assert_equal [ "Sign Up", "Navigate to the page." ], Guide.split_lead("Sign Up: Navigate to the page.")
    assert_equal [ "削除", "在庫から削除します。" ], Guide.split_lead("削除：在庫から削除します。")
    assert_equal [ nil, "Remind at 19:50 every day." ], Guide.split_lead("Remind at 19:50 every day.")
    assert_equal [ nil, "名前（例：おばあちゃん）をつけます。" ], Guide.split_lead("名前（例：おばあちゃん）をつけます。")
  end
end
