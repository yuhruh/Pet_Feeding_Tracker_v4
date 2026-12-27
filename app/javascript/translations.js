export default {
  "en": {
    "javascript": {
      "hello_controller": {
        "hello_world": "Hello World!"
      },
      "left_amount_controller": {
        "eaten": "%{eaten} g eaten · %{percent}%",
        "greater_than_alert": "Should not greater than %{amount}g.",
        "total_ate": "Total Ate: %{amount}(g)",
        "valid_amount": "%{amount}g is valid."
      },
      "tracker_form_controller": {
        "favorite_score": "Favorite Score:",
        "is_valid_amount": "%{amount}g is valid.",
        "last_feed_date": "Last Feed Date:",
        "last_feeding_leftover": "Left in the bowl from the last feeding (%{when}, %{amount}g poured)",
        "last_leftover_too_much": "⚠️ The last feeding was %{amount}g, so no more than that can be left.",
        "left_in_storage": "Left %{amount} g",
        "only_left_in_storage": "⚠️ Only %{amount}g left in storage.",
        "select_wet_food": "Select a favorite or enter manually",
        "should_restock": "should restock",
        "topped_up_amount": "Tops up the %{bowl}g still in the bowl, so %{drawn}g comes from the bag.",
        "wet_amount_filled": "✓ Filled from the last feeding (%{date}). Change it if today's portion is different.",
        "wet_brand_hint": "Tap to pick a saved brand, or type a new one",
        "wet_description_pick_brand": "Choose a brand first to see its saved foods",
        "wet_description_saved": "Tap to pick one of %{number} saved %{brand} foods, or type a new one"
      }
    },
    "trackers": {
      "bulk_delete": {
        "notice": "Selected trackers were successfully deleted."
      },
      "chart": {
        "dry_average": "Dry 7-day avg",
        "dry_food": "Dry Food (g)",
        "temperature_high": "High (%{unit})",
        "temperature_low": "Low (%{unit})",
        "weight": "Weight (kg)",
        "wet_average": "Wet 7-day avg",
        "wet_food": "Wet Food (g)"
      },
      "create": {
        "invalid_last_leftover": "The leftover from the last feeding must be between 0 and %{amount}g.",
        "notice": "Tracker was successfully created."
      },
      "destroy": {
        "notice": "Tracker was successfully destroyed."
      },
      "edit": {
        "add_time": "Add time",
        "cancel_button": "Cancel",
        "come_back_hint": "Add each time %{petname} came back to the bowl.",
        "come_back_label": "Came back to eat at",
        "didnt_come_back": "Didn't come back",
        "edit_details": "Edit details",
        "edit_meal_header": "Edit meal",
        "finish_header": "Finish meal",
        "finish_heading": "Finish this meal",
        "header": "Edit %{petname}'s tracker",
        "left_amount": "Left Amount(g)",
        "left_in_bowl": "Left in the bowl",
        "leftover_discarded": "Leftover thrown away (not topped up)",
        "love_option_1": "💕 Love it So Much",
        "love_option_2": "🔺 So So",
        "love_option_3": "❌ No!!!",
        "love_prompt": "Does %{petname} love it?",
        "love_short": {
          "love_option_1": "💕 Loves it",
          "love_option_2": "🔺 So so",
          "love_option_3": "❌ No!"
        },
        "note": "Note",
        "note_hint": "Anything else, e.g. when %{petname} vomited.",
        "of_served": "g of %{amount} g",
        "optional_heading": "Optional",
        "remove_time": "Remove %{time}",
        "served_at_html": "%{amount} served at %{time}",
        "title": "Edit %{petname}'s Tracker",
        "update_button": "Save changes",
        "weight": "Weight",
        "weight_kg": "Weight (kg)",
        "weight_placeholder": "e.g. 4.5"
      },
      "favorite_food": {
        "hints": {
          "few_meals": "too few meals to tell",
          "only_of_type": "the only %{type} food listed"
        },
        "kibble_prices": "%{petname}'s kibble prices",
        "legend": "The score is the average of all meals of this food, out of 50, with recent meals counting more. The bar shows the score, and the │ mark shows %{petname}'s usual score for that food type: the average of all its foods of that type. ▲ is above usual, ▼ below.",
        "list": {
          "bar_label": "Score %{score} out of 50; usual %{usual}",
          "best_days": "Best days",
          "best_first": "best first",
          "foods_count": {
            "one": "1 food",
            "other": "%{count} foods"
          },
          "how": "How is the score worked out?",
          "meals_short": {
            "one": "1 meal",
            "other": "%{count} meals"
          },
          "no_match": "No foods match your search.",
          "search_label": "Search favorite foods",
          "search_placeholder": "Search brand or food",
          "see_all": "See all %{count} %{type} foods ›",
          "see_meals": "See its meals ›",
          "title": "%{petname}'s favorite foods",
          "usual": "usual score"
        },
        "meals": {
          "one": "from 1 meal since %{date}",
          "other": "from %{count} meals since %{date}"
        },
        "no_record": "%{petname} does not have any eating record yet 😿",
        "vs_usual": {
          "above": "▲ %{diff} above the usual %{type} score (%{usual})",
          "below": "▼ %{diff} below the usual %{type} score (%{usual})",
          "same": "= the usual %{type} score (%{usual})"
        }
      },
      "food_types": {
        "freeze_dried": "Freeze-Dried",
        "kibble": "Kibble",
        "other": "Other",
        "wet": "Wet"
      },
      "form": {
        "amount": "Amount(g)",
        "amount_hint": "Only input number/float number without unit",
        "amount_placeholder": "Please just enter number",
        "brand": "Brand",
        "date": "Date",
        "description": "Description",
        "discard_bowl_leftover": "Threw away what was left in the bowl (not topping up)",
        "dry_food_list": "Dry Food List",
        "feed_time": "Feed time",
        "food_type": "Food type",
        "freeze_dried": "🧆 Freeze-Dried",
        "hungry": "Hungry",
        "hungry_prompt": "Is %{petname} hungry? Please select...",
        "kibble": "🧆 Kibble",
        "meal_heading": "The meal",
        "no_storage_message": "There is no \"%{type}\" storage in dry food. Please add it first.",
        "note": "Note",
        "note_placeholder": "e.g. vomited after eating",
        "optional": "(optional)",
        "other": "🌯 Other",
        "prompt": "Please Select Food Type",
        "select_dry_food": "Select a dry food or enter manually",
        "select_favorite_or_enter_manually": "Select a favorite or enter manually",
        "wet": "🍲 Wet",
        "wet_food_list": "Wet food list"
      },
      "hungry_options": {
        "ate_a_little": "🔺 No, not really. Ate A Little",
        "eat_right_away": "💖 Yes, eat right away",
        "not_interested": "❌ No, not interested"
      },
      "import": {
        "alert": "Only CSV please",
        "alert_rate_limit": "Too many imports. Please wait a few minutes and try again.",
        "notice": "%{petname}'s trackers imported!"
      },
      "index": {
        "all_foods": "All",
        "all_time": "All time",
        "apply_custom_range": "Apply Custom Range",
        "back_at": "back at %{times}",
        "brand": "Brand",
        "chart_h_axis_title": "Date",
        "chart_range": "Chart Range:",
        "chart_title": "Amount & Weight Over Time",
        "chart_v_axis_amount": "Amount (g)",
        "chart_v_axis_weight": "Weight (kg)",
        "clear": "Clear",
        "close": "Close",
        "confirm_delete": "Are you sure you want to delete the selected trackers?",
        "copy_description": "Copy description",
        "custom": "Custom",
        "custom_range_title": "%{from} – %{to}",
        "day_dry": "dry %{grams} g",
        "day_format": "%-d %b",
        "day_total": "%{meals} · %{grams} g eaten",
        "day_wet": "wet %{grams} g",
        "day_year_format": "%-d %b %Y",
        "delete_selected": "Delete Selected",
        "description": "Description",
        "description_copied": "Copied",
        "download_chart": "Download Chart",
        "end_date": "To",
        "export_all_csv": "Export all records",
        "export_csv": "Export to CSV",
        "export_filtered_csv": "Export filtered records (%{count})",
        "favorites": "Favorites",
        "food_type": "Food Type",
        "grams_eaten": "%{grams} g eaten",
        "grams_served": "%{grams} g served",
        "hungry_short": {
          "ate_a_little": "🔺 Ate a little",
          "eat_right_away": "💖 Ate right away",
          "not_interested": "❌ Not interested"
        },
        "import_button": "Import",
        "import_csv": "Import CSV File",
        "import_hint": "Only CSV file can be imported",
        "invalid_date_range": "Invalid date range: start date cannot be after end date.",
        "items_per_page": "Items per page:",
        "last_120_days": "Last 120 days",
        "last_180_days": "Last 180 days",
        "last_30_days": "Last 30 days",
        "last_7_days": "Last 7 days",
        "last_fed_on": "last fed %{date} %{time}",
        "last_fed_today": "last fed %{time} today",
        "litter_observations": {
          "empty": "None in the last 30 days.",
          "title": "Litter observations, last 30 days"
        },
        "live_waiting": "New meal or care from another device",
        "meals_count": {
          "one": "1 meal",
          "other": "%{formatted} meals"
        },
        "more": "More",
        "more_filters": "More filters",
        "new_meal": "New meal",
        "new_tracker_link": "New tracker for %{petname}",
        "no_data_for_chart": "No tracking data available to display the chart.",
        "no_data_in_range": "No data available in the selected date range.",
        "no_revisit": "didn't come back",
        "no_trackers_found": "No %{petname}'s trackers found.",
        "note": "Note",
        "range_short": {
          "all_time": "All",
          "last_120_days": "120d",
          "last_180_days": "180d",
          "last_30_days": "30d",
          "last_7_days": "7d",
          "year_to_date": "YTD"
        },
        "search": "Search",
        "search_label": "Search meals",
        "search_placeholder": "Search brand, food or note…",
        "select_all": "Select all",
        "select_meal": "Select the %{time} %{brand} meal",
        "share_link": "Share Page",
        "share_settings": {
          "copied": "Copied ✅",
          "copy": "Copy",
          "durations": {
            "1_day": "1 day",
            "30_days": "30 days",
            "7_days": "7 days",
            "never": "Until I turn it off"
          },
          "expires_in": "Link works for",
          "link_label": "Share link",
          "new_link_button": "Create a new link",
          "new_link_confirm": "Create a new link? The current link will stop working.",
          "status_expired": "The share link has expired. Turn on a new link to share again.",
          "status_expires": "Sharing is on. The link stops working on %{time}.",
          "status_no_expiry": "Sharing is on. The link works until you turn it off or create a new one.",
          "status_off": "Sharing is off. No one can open this pet's shared page.",
          "title": "Share link settings",
          "turn_off_button": "Turn off sharing",
          "turn_off_confirm": "Turn off sharing? The current link will stop working.",
          "turn_on_button": "Turn on share link",
          "warning": "Anyone with the link can see this pet's feeding records and charts without signing in."
        },
        "short_date_format": "%-d %b",
        "start_date": "From",
        "status": {
          "needs_details": "Needs hungry / love",
          "needs_leftover": "Needs leftover",
          "needs_revisits": "Needs revisit times",
          "new_food": "New food"
        },
        "switch_cat": "Switch to another pet",
        "tiles": {
          "down": "▼ %{change} vs the week before",
          "dry": "Dry",
          "meals": {
            "one": "1 meal",
            "other": "%{count} meals"
          },
          "no_weight": "not weighed yet",
          "none_yet": "none yet today",
          "out_of_50": "favorite score, out of 50",
          "percent_eaten": "%{percent}% eaten",
          "same": "same as the week before",
          "today": "Today",
          "up": "▲ %{change} vs the week before",
          "week_score": "Avg score (7 days)",
          "weight": "Weight",
          "wet": "Wet",
          "yesterday": "Yesterday",
          "yesterday_dry": "Yesterday kibble %{kibble} g · freeze-dried %{freeze_dried} g",
          "yesterday_meals": "Yesterday %{meals}",
          "yesterday_none": "No meals yesterday"
        },
        "title": "%{petname}'s Trackers",
        "to_finish": "To finish",
        "today_heading": "Today · %{day}",
        "weekday_format": "%a · %-d %b",
        "weekday_year_format": "%a · %-d %b %Y",
        "year_band": "%{year}",
        "year_to_date": "Year To Date",
        "yesterday_heading": "Yesterday · %{day}"
      },
      "new": {
        "add_button": "Add a record for %{petname}",
        "back_button": "Back to %{petname}'s record",
        "header": "New meal",
        "title": "New Tracker"
      },
      "set_tracker": {
        "alert": "Tracker not found."
      },
      "show": {
        "back_button": "Back to trackers",
        "confirm": "Are you sure?",
        "destroy_button": "Destroy this tracker",
        "edit_button": "Edit this tracker",
        "header": "Showing tracker",
        "title": "Showing tracker"
      },
      "todo": {
        "all_on_today": "All jobs on Today ›",
        "ask_html": "Hide until tomorrow? It comes back tomorrow if these aren't done. You can still open them from <b>To do</b>.",
        "ask_short": "Hide until tomorrow? It comes back if not done.",
        "button_count": {
          "one": "%{count} job to do",
          "other": "%{count} jobs to do"
        },
        "cancel": "Cancel",
        "chip": {
          "overdue": "%{count} overdue",
          "soon": "%{count} coming up",
          "soon_short": "%{count} soon",
          "today": "%{count} today"
        },
        "food_left": "%{left} left",
        "hide": "Hide the to-do strip",
        "hide_today": "Hide today",
        "more_coming": "%{count} coming up",
        "runs_out_on": "runs out %{date}",
        "runs_out_today": "runs out today",
        "runs_out_tomorrow": "runs out tomorrow",
        "title": "To do"
      },
      "tracker": {
        "amount": "amount (g)",
        "brand": "brand",
        "come_back_to_eat": "come back to eat",
        "confirm": "Are you sure to delete it?",
        "date": "Date",
        "delete": "delete",
        "description": "description",
        "edit": "edit",
        "favorite_score": "favorite score(ref)",
        "food_type": "food type",
        "hungry": "hungry?",
        "left_amount": "left amount (g)",
        "no_trackers_found": "No %{petname}'s trackers found. How about adding it right now?",
        "note": "note",
        "number": "#",
        "result": "result",
        "time": "time",
        "total_ate_amount": "total ate amount (g)",
        "weight": "weight (kg)"
      },
      "update": {
        "notice": "Tracker was successfully updated."
      }
    }
  },
  "ja": {
    "javascript": {
      "hello_controller": {
        "hello_world": "こんにちは、世界！"
      },
      "left_amount_controller": {
        "eaten": "%{eaten} g 食べた · %{percent}%",
        "greater_than_alert": "%{amount}g を超えることはできません。",
        "total_ate": "完食：%{amount}(g)",
        "valid_amount": "%{amount}g は有効です。"
      },
      "tracker_form_controller": {
        "favorite_score": "お気に入りスコア:",
        "is_valid_amount": "%{amount}g は有効な量です。",
        "last_feed_date": "最終給餌日:",
        "last_feeding_leftover": "前回（%{when}、%{amount}g）の器の残量",
        "last_leftover_too_much": "⚠️ 前回は %{amount}g なので、それ以上は残りません。",
        "left_in_storage": "残り %{amount} g",
        "only_left_in_storage": "⚠️ 在庫は残り %{amount}g です。",
        "select_wet_food": "お気に入りを選択するか、手動で入力してください",
        "should_restock": "補充が必要です",
        "topped_up_amount": "器に残っている %{bowl}g に継ぎ足すので、袋から使うのは %{drawn}g です。",
        "wet_amount_filled": "✓ 前回の給餌（%{date}）の量を入力しました。今日の量が違う場合は変更してください。",
        "wet_brand_hint": "タップして保存済みのブランドを選ぶか、新しいブランドを入力",
        "wet_description_pick_brand": "ブランドを先に選ぶと、保存済みのフードが表示されます",
        "wet_description_saved": "タップして保存済みの %{brand} のフード %{number} 件から選ぶか、新しく入力"
      }
    },
    "trackers": {
      "bulk_delete": {
        "notice": "選択したトラッカーは正常に削除されました。"
      },
      "chart": {
        "dry_average": "ドライ 7日平均",
        "dry_food": "ドライフード (g)",
        "temperature_high": "最高 (%{unit})",
        "temperature_low": "最低 (%{unit})",
        "weight": "体重 (kg)",
        "wet_average": "ウェット 7日平均",
        "wet_food": "ウェットフード (g)"
      },
      "create": {
        "invalid_last_leftover": "前回の残量は 0〜%{amount}g の間で入力してください。",
        "notice": "トラッカーは正常に作成されました。"
      },
      "destroy": {
        "notice": "トラッカーは正常に削除されました。"
      },
      "edit": {
        "add_time": "時刻を追加",
        "cancel_button": "キャンセル",
        "come_back_hint": "%{petname}が食べに戻った時刻を追加します。",
        "come_back_label": "また食べに来た時刻",
        "didnt_come_back": "戻ってこなかった",
        "edit_details": "詳細を編集",
        "edit_meal_header": "食事を編集",
        "finish_header": "食事を記録",
        "finish_heading": "この食事を記録",
        "header": "%{petname}のトラッカーを編集",
        "left_amount": "残量(g)",
        "left_in_bowl": "お皿の残り",
        "leftover_discarded": "残りは捨てた（継ぎ足していない）",
        "love_option_1": "💕 とても気に入った",
        "love_option_2": "🔺 まあまあ",
        "love_option_3": "❌ 全然!!!",
        "love_prompt": "%{petname}はこれを気に入りましたか？",
        "love_short": {
          "love_option_1": "💕 大好き",
          "love_option_2": "🔺 まあまあ",
          "love_option_3": "❌ 好きじゃない"
        },
        "note": "メモ",
        "note_hint": "そのほかのメモ。例：%{petname}が吐いたとき。",
        "of_served": "g（%{amount} g 中）",
        "optional_heading": "任意",
        "remove_time": "%{time} を削除",
        "served_at_html": "%{time} に %{amount}",
        "title": "%{petname}のトラッカーを編集",
        "update_button": "変更を保存",
        "weight": "体重",
        "weight_kg": "体重 (kg)",
        "weight_placeholder": "例：4.5"
      },
      "favorite_food": {
        "hints": {
          "few_meals": "食数が少なく、まだ判断できません",
          "only_of_type": "リストで唯一の%{type}"
        },
        "kibble_prices": "%{petname}のフード価格",
        "legend": "スコアはこのフードの全食事の平均（50点満点）で、最近の食事ほど重く数えます。バーがスコア、│ の印は%{petname}のそのフードタイプのいつものスコア（そのタイプの全フードの平均）です。▲ はいつもより上、▼ は下。",
        "list": {
          "bar_label": "スコア %{score}（50点満点）、いつもは %{usual}",
          "best_days": "ベストな日",
          "best_first": "好きな順",
          "foods_count": {
            "one": "1種類",
            "other": "%{count}種類"
          },
          "how": "スコアの計算方法",
          "meals_short": {
            "one": "1食",
            "other": "%{count}食"
          },
          "no_match": "検索に合うフードはありません。",
          "search_label": "お気に入りフードを検索",
          "search_placeholder": "ブランドやフードで検索",
          "see_all": "%{type}フード%{count}種類をすべて見る ›",
          "see_meals": "このフードの食事を見る ›",
          "title": "%{petname}のお気に入りフード",
          "usual": "いつものスコア"
        },
        "meals": "%{date} から %{count} 食",
        "no_record": "%{petname}にはまだ食事の記録がありません 😿",
        "vs_usual": {
          "above": "▲ いつもの%{type}のスコア（%{usual}）より %{diff} 高い",
          "below": "▼ いつもの%{type}のスコア（%{usual}）より %{diff} 低い",
          "same": "＝ いつもの%{type}のスコア（%{usual}）と同じ"
        }
      },
      "food_types": {
        "freeze_dried": "フリーズドライ",
        "kibble": "ドライフード",
        "other": "その他",
        "wet": "ウェット"
      },
      "form": {
        "amount": "量(g)",
        "amount_hint": "単位なしで数値/浮動小数点数を入力してください",
        "amount_placeholder": "数値を入力してください",
        "brand": "ブランド",
        "date": "日付",
        "description": "説明",
        "discard_bowl_leftover": "器の残りは捨てた（継ぎ足さない）",
        "dry_food_list": "ドライフードリスト",
        "feed_time": "給餌時間",
        "food_type": "食事の種類",
        "freeze_dried": "🧆 フリーズドライ",
        "hungry": "空腹",
        "hungry_prompt": "%{petname}はお腹が空いていますか？選択してください...",
        "kibble": "🧆 ドライフード",
        "meal_heading": "食事",
        "no_storage_message": "ドライフードに「%{type}」の保管場所がありません。先に追加してください。",
        "note": "メモ",
        "note_placeholder": "例：食後に吐いた",
        "optional": "（任意）",
        "other": "🌯 その他",
        "prompt": "食事の種類を選択してください",
        "select_dry_food": "ドライフードを選択するか、手動で入力してください",
        "select_favorite_or_enter_manually": "お気に入りを選択するか、手動で入力してください",
        "wet": "🍲 ウェット",
        "wet_food_list": "ウェットフードリスト"
      },
      "hungry_options": {
        "ate_a_little": "🔺 あまり食べませんでしたが、少し食べました",
        "eat_right_away": "💖 はい、すぐに食べます",
        "not_interested": "❌ いいえ、興味ありません"
      },
      "import": {
        "alert": "CSVファイルのみお願いします",
        "alert_rate_limit": "インポートが多すぎます。数分待ってからもう一度お試しください。",
        "notice": "%{petname}のトラッカーがインポートされました！"
      },
      "index": {
        "all_foods": "すべて",
        "all_time": "全期間",
        "apply_custom_range": "カスタム範囲を適用",
        "back_at": "戻って食べた：%{times}",
        "brand": "ブランド",
        "chart_h_axis_title": "日付",
        "chart_range": "チャート範囲：",
        "chart_title": "量と体重の経時変化",
        "chart_v_axis_amount": "量 (g)",
        "chart_v_axis_weight": "体重 (kg)",
        "clear": "クリア",
        "close": "閉じる",
        "confirm_delete": "選択したトラッカーを削除してもよろしいですか？",
        "copy_description": "説明をコピー",
        "custom": "カスタム",
        "custom_range_title": "%{from} – %{to}",
        "day_dry": "ドライ %{grams} g",
        "day_format": "%-m月%-d日",
        "day_total": "%{meals} · %{grams} g 食べた",
        "day_wet": "ウェット %{grams} g",
        "day_year_format": "%Y年%-m月%-d日",
        "delete_selected": "選択した項目を削除",
        "description": "説明",
        "description_copied": "コピーしました",
        "download_chart": "チャートをダウンロード",
        "end_date": "終了",
        "export_all_csv": "すべての記録をエクスポート",
        "export_csv": "CSVにエクスポート",
        "export_filtered_csv": "絞り込んだ記録をエクスポート（%{count}件）",
        "favorites": "お気に入り",
        "food_type": "食事の種類",
        "grams_eaten": "%{grams} g 食べた",
        "grams_served": "%{grams} g あげた",
        "hungry_short": {
          "ate_a_little": "🔺 少し食べた",
          "eat_right_away": "💖 すぐ食べた",
          "not_interested": "❌ 興味なし"
        },
        "import_button": "インポート",
        "import_csv": "CSVファイルをインポート",
        "import_hint": "CSVファイルのみインポートできます",
        "invalid_date_range": "無効な日付範囲：開始日を終了日より後にすることはできません。",
        "items_per_page": "ページあたりのアイテム数：",
        "last_120_days": "過去120日間",
        "last_180_days": "過去180日間",
        "last_30_days": "過去30日間",
        "last_7_days": "過去7日間",
        "last_fed_on": "最後の食事：%{date} %{time}",
        "last_fed_today": "最後の食事：今日 %{time}",
        "litter_observations": {
          "empty": "過去30日はありません。",
          "title": "トイレの観察（過去30日）"
        },
        "live_waiting": "別の端末で食事やお世話の記録がありました",
        "meals_count": {
          "one": "1 食",
          "other": "%{formatted} 食"
        },
        "more": "その他",
        "more_filters": "詳細な絞り込み",
        "new_meal": "食事を追加",
        "new_tracker_link": "%{petname}の新しいトラッカー",
        "no_data_for_chart": "チャートを表示するための追跡データがありません。",
        "no_data_in_range": "選択した日付範囲に利用できるデータがありません。",
        "no_revisit": "戻ってこなかった",
        "no_trackers_found": "%{petname}のトラッカーが見つかりません。",
        "note": "メモ",
        "range_short": {
          "all_time": "全期間",
          "last_120_days": "120日",
          "last_180_days": "180日",
          "last_30_days": "30日",
          "last_7_days": "7日",
          "year_to_date": "今年"
        },
        "search": "検索",
        "search_label": "食事を検索",
        "search_placeholder": "ブランド・フード・メモを検索…",
        "select_all": "すべて選択",
        "select_meal": "%{time} の %{brand} を選択",
        "share_link": "ページを共有",
        "share_settings": {
          "copied": "コピーしました ✅",
          "copy": "コピー",
          "durations": {
            "1_day": "1日",
            "30_days": "30日",
            "7_days": "7日",
            "never": "オフにするまで"
          },
          "expires_in": "リンクの有効期間",
          "link_label": "共有リンク",
          "new_link_button": "新しいリンクを作成",
          "new_link_confirm": "新しいリンクを作成しますか？現在のリンクは無効になります。",
          "status_expired": "共有リンクの有効期限が切れました。再度共有するには新しいリンクをオンにしてください。",
          "status_expires": "共有はオンです。リンクは%{time}に無効になります。",
          "status_no_expiry": "共有はオンです。オフにするか新しいリンクを作成するまで、リンクは有効です。",
          "status_off": "共有はオフです。このペットの共有ページは誰も開けません。",
          "title": "共有リンクの設定",
          "turn_off_button": "共有をオフにする",
          "turn_off_confirm": "共有をオフにしますか？現在のリンクは無効になります。",
          "turn_on_button": "共有リンクをオンにする",
          "warning": "リンクを知っている人は誰でも、サインインせずにこのペットの給餌記録とグラフを閲覧できます。"
        },
        "short_date_format": "%-m/%-d",
        "start_date": "開始",
        "status": {
          "needs_details": "空腹／好みが未入力",
          "needs_leftover": "残量が未入力",
          "needs_revisits": "戻った時間が未入力",
          "new_food": "初めてのフード"
        },
        "switch_cat": "ほかのペットに切り替え",
        "tiles": {
          "down": "▼ 前週より %{change} 低い",
          "dry": "ドライ",
          "meals": {
            "one": "1 食",
            "other": "%{count} 食"
          },
          "no_weight": "まだ測っていません",
          "none_yet": "今日はまだなし",
          "out_of_50": "お気に入りスコア（50点満点）",
          "percent_eaten": "%{percent}% 食べた",
          "same": "前週と同じ",
          "today": "今日",
          "up": "▲ 前週より %{change} 高い",
          "week_score": "平均スコア（7日）",
          "weight": "体重",
          "wet": "ウェット",
          "yesterday": "昨日",
          "yesterday_dry": "昨日 ドライフード %{kibble} g · フリーズドライ %{freeze_dried} g",
          "yesterday_meals": "昨日 %{meals}",
          "yesterday_none": "昨日はなし"
        },
        "title": "%{petname}のトラッカー",
        "to_finish": "未完了",
        "today_heading": "今日 · %{day}",
        "weekday_format": "%-m月%-d日（%a）",
        "weekday_year_format": "%Y年%-m月%-d日（%a）",
        "year_band": "%{year}年",
        "year_to_date": "今年",
        "yesterday_heading": "昨日 · %{day}"
      },
      "new": {
        "add_button": "%{petname}の記録を追加",
        "back_button": "%{petname}の記録に戻る",
        "header": "食事を追加",
        "title": "新しいトラッカー"
      },
      "set_tracker": {
        "alert": "トラッカーが見つかりません。"
      },
      "show": {
        "back_button": "トラッカーに戻る",
        "confirm": "よろしいですか？",
        "destroy_button": "このトラッカーを破棄",
        "edit_button": "このトラッカーを編集",
        "header": "トラッカーを表示中",
        "title": "トラッカーを表示中"
      },
      "todo": {
        "all_on_today": "すべては今日のページで ›",
        "ask_html": "明日まで非表示にしますか？終わっていなければ明日また表示されます。<b>やること</b>からいつでも開けます。",
        "ask_short": "明日まで非表示？終わっていなければ明日また表示されます。",
        "button_count": {
          "one": "やること %{count} 件",
          "other": "やること %{count} 件"
        },
        "cancel": "キャンセル",
        "chip": {
          "overdue": "期限切れ %{count}",
          "soon": "もうすぐ %{count}",
          "soon_short": "もうすぐ %{count}",
          "today": "今日 %{count}"
        },
        "food_left": "残り %{left}",
        "hide": "やることバーを隠す",
        "hide_today": "今日は非表示",
        "more_coming": "ほかにもうすぐ %{count} 件",
        "runs_out_on": "%{date}になくなります",
        "runs_out_today": "今日なくなります",
        "runs_out_tomorrow": "明日なくなります",
        "title": "やること"
      },
      "tracker": {
        "amount": "量 (g)",
        "brand": "ブランド",
        "come_back_to_eat": "戻って食べる",
        "confirm": "削除してもよろしいですか？",
        "date": "日付",
        "delete": "削除",
        "description": "説明",
        "edit": "編集",
        "favorite_score": "お気に入りスコア(参考)",
        "food_type": "食事の種類",
        "hungry": "空腹？",
        "left_amount": "残量 (g)",
        "no_trackers_found": "%{petname}のトラッカーが見つかりません。今すぐ追加しませんか？",
        "note": "メモ",
        "number": "#",
        "result": "結果",
        "time": "時間",
        "total_ate_amount": "総食事量 (g)",
        "weight": "体重 (kg)"
      },
      "update": {
        "notice": "トラッカーは正常に更新されました。"
      }
    }
  },
  "zh-TW": {
    "javascript": {
      "hello_controller": {
        "hello_world": "你好，世界！"
      },
      "left_amount_controller": {
        "eaten": "吃了 %{eaten} g · %{percent}%",
        "greater_than_alert": "不應超過 %{amount} 克。",
        "total_ate": "總共吃: %{amount}(克)",
        "valid_amount": "%{amount} 克是有效數量。"
      },
      "tracker_form_controller": {
        "favorite_score": "喜愛程度分數:",
        "is_valid_amount": "%{amount} 克是有效數量。",
        "last_feed_date": "上次餵食日期:",
        "last_feeding_leftover": "上一餐（%{when}，倒了 %{amount} 克）碗裡剩下的份量",
        "last_leftover_too_much": "⚠️ 上一餐只倒了 %{amount} 克，剩下的不會超過這個份量。",
        "left_in_storage": "剩下 %{amount} 克",
        "only_left_in_storage": "⚠️ 庫存僅剩 %{amount} 克。",
        "select_wet_food": "選擇一個最愛或手動輸入",
        "should_restock": "應該補貨了",
        "topped_up_amount": "碗裡還有 %{bowl} 克，補添後只從袋中取用 %{drawn} 克。",
        "wet_amount_filled": "✓ 已帶入上次餵食的份量（%{date}）。今天份量不同的話請修改。",
        "wet_brand_hint": "點一下選擇已存的品牌，或輸入新品牌",
        "wet_description_pick_brand": "先選品牌，就能看到該品牌已存的食物",
        "wet_description_saved": "點一下從 %{number} 種已存的 %{brand} 食物中選擇，或輸入新的"
      }
    },
    "trackers": {
      "bulk_delete": {
        "notice": "已成功刪除所選的飲食紀錄。"
      },
      "chart": {
        "dry_average": "乾糧 7 日平均",
        "dry_food": "乾糧 (克)",
        "temperature_high": "最高溫 (%{unit})",
        "temperature_low": "最低溫 (%{unit})",
        "weight": "體重 (公斤)",
        "wet_average": "濕食 7 日平均",
        "wet_food": "濕食 (克)"
      },
      "create": {
        "invalid_last_leftover": "上一餐的剩餘份量必須介於 0 到 %{amount} 克之間。",
        "notice": "飲食紀錄已成功建立。"
      },
      "destroy": {
        "notice": "飲食紀錄已成功刪除。"
      },
      "edit": {
        "add_time": "新增時間",
        "cancel_button": "取消",
        "come_back_hint": "加入%{petname}每次回來吃的時間。",
        "come_back_label": "回來吃的時間",
        "didnt_come_back": "沒有回來吃",
        "edit_details": "編輯詳細資料",
        "edit_meal_header": "編輯這一餐",
        "finish_header": "完成這一餐",
        "finish_heading": "完成這一餐",
        "header": "編輯%{petname}的紀錄",
        "left_amount": "剩餘份量(克)",
        "left_in_bowl": "碗裡剩下",
        "leftover_discarded": "剩餘的已倒掉（沒有補添）",
        "love_option_1": "💕 非常喜歡",
        "love_option_2": "🔺 普通",
        "love_option_3": "❌ 不!!!",
        "love_prompt": "%{petname}喜歡嗎？",
        "love_short": {
          "love_option_1": "💕 很喜歡",
          "love_option_2": "🔺 普通",
          "love_option_3": "❌ 不喜歡"
        },
        "note": "備註",
        "note_hint": "其他想記下的事，例如%{petname}吐了。",
        "of_served": "g，共 %{amount} g",
        "optional_heading": "選填",
        "remove_time": "移除 %{time}",
        "served_at_html": "%{time} 餵了 %{amount}",
        "title": "編輯%{petname}的紀錄",
        "update_button": "儲存變更",
        "weight": "體重",
        "weight_kg": "體重 (kg)",
        "weight_placeholder": "例如 4.5"
      },
      "favorite_food": {
        "hints": {
          "few_meals": "餐數太少，還看不出來",
          "only_of_type": "列表中唯一的%{type}"
        },
        "kibble_prices": "%{petname} 的飼料價格",
        "legend": "分數是這個食物所有餐點的平均（滿分 50），越近的餐點算得越多。長條是分數，│ 記號是%{petname}這類食物的平常分數：牠吃過的這類食物的平均。▲ 高於平常，▼ 低於平常。",
        "list": {
          "bar_label": "分數 %{score}（滿分 50）；平常 %{usual}",
          "best_days": "最佳的日子",
          "best_first": "最愛的排前面",
          "foods_count": {
            "one": "1 種食物",
            "other": "%{count} 種食物"
          },
          "how": "分數怎麼算？",
          "meals_short": {
            "one": "1 餐",
            "other": "%{count} 餐"
          },
          "no_match": "沒有符合搜尋的食物。",
          "search_label": "搜尋最愛的食物",
          "search_placeholder": "搜尋品牌或食物",
          "see_all": "看全部 %{count} 種%{type}食物 ›",
          "see_meals": "看這個食物的餐點 ›",
          "title": "%{petname} 最愛的食物",
          "usual": "平常分數"
        },
        "meals": "根據 %{count} 餐，從 %{date} 起",
        "no_record": "%{petname}還沒有任何飲食記錄 😿",
        "vs_usual": {
          "above": "▲ 比平常的%{type}分數（%{usual}）高 %{diff}",
          "below": "▼ 比平常的%{type}分數（%{usual}）低 %{diff}",
          "same": "＝ 平常的%{type}分數（%{usual}）"
        }
      },
      "food_types": {
        "freeze_dried": "凍乾",
        "kibble": "乾飼料",
        "other": "其他",
        "wet": "濕食"
      },
      "form": {
        "amount": "份量(克)",
        "amount_hint": "僅輸入數字/浮點數，不含單位",
        "amount_placeholder": "僅需輸入數字",
        "brand": "品牌",
        "date": "日期",
        "description": "描述",
        "discard_bowl_leftover": "碗裡剩下的已倒掉（不是補添）",
        "dry_food_list": "乾糧清單",
        "feed_time": "餵食時間",
        "food_type": "食物類型",
        "freeze_dried": "🧆 凍乾",
        "hungry": "飢餓程度",
        "hungry_prompt": "%{petname}餓了嗎？請選擇...",
        "kibble": "🧆 乾飼料",
        "meal_heading": "這一餐",
        "no_storage_message": "乾糧中沒有「%{type}」的庫存。請先新增。",
        "note": "備註",
        "note_placeholder": "例如：吃完後吐了",
        "optional": "（選填）",
        "other": "🌯 其他",
        "prompt": "請選擇食物類型",
        "select_dry_food": "選擇乾糧或手動輸入",
        "select_favorite_or_enter_manually": "選擇最愛的罐罐或手動輸入",
        "wet": "🍲 濕食",
        "wet_food_list": "濕食清單"
      },
      "hungry_options": {
        "ate_a_little": "🔺 不太餓，但吃了一點",
        "eat_right_away": "💖 是，很餓，馬上吃",
        "not_interested": "❌ 不太餓，沒興趣"
      },
      "import": {
        "alert": "只能使用CSV檔案",
        "alert_rate_limit": "匯入次數過多。請稍候幾分鐘再試。",
        "notice": "%{petname}的飲食紀錄已匯入！"
      },
      "index": {
        "all_foods": "全部",
        "all_time": "所有時間",
        "apply_custom_range": "套用自訂範圍",
        "back_at": "回來吃：%{times}",
        "brand": "品牌",
        "chart_h_axis_title": "日期",
        "chart_range": "圖表範圍：",
        "chart_title": "總進食量與體重變化",
        "chart_v_axis_amount": "進食量 (克)",
        "chart_v_axis_weight": "體重 (公斤)",
        "clear": "清除",
        "close": "關閉",
        "confirm_delete": "您確定要刪除所選的飲食紀錄嗎？",
        "copy_description": "複製描述",
        "custom": "自訂",
        "custom_range_title": "%{from} – %{to}",
        "day_dry": "乾食 %{grams} g",
        "day_format": "%-m月%-d日",
        "day_total": "%{meals} · 吃了 %{grams} g",
        "day_wet": "濕食 %{grams} g",
        "day_year_format": "%Y年%-m月%-d日",
        "delete_selected": "刪除所選項目",
        "description": "描述",
        "description_copied": "已複製",
        "download_chart": "下載圖表",
        "end_date": "到",
        "export_all_csv": "下載全部紀錄",
        "export_csv": "下載為CSV",
        "export_filtered_csv": "下載篩選後的紀錄（%{count}筆）",
        "favorites": "最愛",
        "food_type": "食物類型",
        "grams_eaten": "吃了 %{grams} g",
        "grams_served": "放了 %{grams} g",
        "hungry_short": {
          "ate_a_little": "🔺 吃了一點",
          "eat_right_away": "💖 馬上吃",
          "not_interested": "❌ 沒興趣"
        },
        "import_button": "上傳",
        "import_csv": "上傳 CSV 檔案",
        "import_hint": "只能上傳CSV檔案",
        "invalid_date_range": "無效的日期範圍：開始日期不能晚於結束日期。",
        "items_per_page": "每頁顯示項目數：",
        "last_120_days": "最近120天",
        "last_180_days": "最近180天",
        "last_30_days": "最近30天",
        "last_7_days": "最近7天",
        "last_fed_on": "最後餵食：%{date} %{time}",
        "last_fed_today": "最後餵食：今天 %{time}",
        "litter_observations": {
          "empty": "近 30 天沒有紀錄。",
          "title": "近 30 天的貓砂盆觀察"
        },
        "live_waiting": "其他裝置有新的餐點或照護紀錄",
        "meals_count": {
          "one": "1 餐",
          "other": "%{formatted} 餐"
        },
        "more": "更多",
        "more_filters": "更多篩選",
        "new_meal": "新增餐點",
        "new_tracker_link": "為%{petname}新增飲食紀錄",
        "no_data_for_chart": "沒有可用的數據來顯示圖表。",
        "no_data_in_range": "所選日期範圍內沒有可用資料。",
        "no_revisit": "沒有回來吃",
        "no_trackers_found": "找不到%{petname}的紀錄。",
        "note": "備註",
        "range_short": {
          "all_time": "全部",
          "last_120_days": "120天",
          "last_180_days": "180天",
          "last_30_days": "30天",
          "last_7_days": "7天",
          "year_to_date": "今年"
        },
        "search": "搜尋",
        "search_label": "搜尋餐點",
        "search_placeholder": "搜尋品牌、食物或備註…",
        "select_all": "全選",
        "select_meal": "選擇 %{time} 的 %{brand}",
        "share_link": "分享頁面",
        "share_settings": {
          "copied": "已複製 ✅",
          "copy": "複製",
          "durations": {
            "1_day": "1 天",
            "30_days": "30 天",
            "7_days": "7 天",
            "never": "直到我關閉為止"
          },
          "expires_in": "連結有效期間",
          "link_label": "分享連結",
          "new_link_button": "建立新連結",
          "new_link_confirm": "要建立新連結嗎？目前的連結將會失效。",
          "status_expired": "分享連結已過期。請開啟新的連結以再次分享。",
          "status_expires": "分享已開啟。連結將於 %{time} 失效。",
          "status_no_expiry": "分享已開啟。連結會持續有效，直到您關閉分享或建立新連結。",
          "status_off": "分享已關閉，沒有人能開啟這隻寵物的分享頁面。",
          "title": "分享連結設定",
          "turn_off_button": "關閉分享",
          "turn_off_confirm": "要關閉分享嗎？目前的連結將會失效。",
          "turn_on_button": "開啟分享連結",
          "warning": "任何取得連結的人都可以不必登入就查看這隻寵物的餵食紀錄與圖表。"
        },
        "short_date_format": "%-m/%-d",
        "start_date": "從",
        "status": {
          "needs_details": "待填飢餓／喜愛",
          "needs_leftover": "待填剩餘量",
          "needs_revisits": "待填回來吃的時間",
          "new_food": "新食物"
        },
        "switch_cat": "換看其他寵物",
        "tiles": {
          "down": "▼ 比前一週低 %{change}",
          "dry": "乾食",
          "meals": {
            "one": "1 餐",
            "other": "%{count} 餐"
          },
          "no_weight": "還沒量過",
          "none_yet": "今天還沒有",
          "out_of_50": "喜愛分數，滿分 50",
          "percent_eaten": "吃了 %{percent}%",
          "same": "與前一週相同",
          "today": "今天",
          "up": "▲ 比前一週高 %{change}",
          "week_score": "平均分數（7 天）",
          "weight": "體重",
          "wet": "濕食",
          "yesterday": "昨天",
          "yesterday_dry": "昨天 乾飼料 %{kibble} g · 凍乾 %{freeze_dried} g",
          "yesterday_meals": "昨天 %{meals}",
          "yesterday_none": "昨天沒有餐點"
        },
        "title": "%{petname}的紀錄",
        "to_finish": "待完成",
        "today_heading": "今天 · %{day}",
        "weekday_format": "%-m月%-d日（%a）",
        "weekday_year_format": "%Y年%-m月%-d日（%a）",
        "year_band": "%{year}年",
        "year_to_date": "今年迄今",
        "yesterday_heading": "昨天 · %{day}"
      },
      "new": {
        "add_button": "為%{petname}新增飲食紀錄",
        "back_button": "返回%{petname}的飲食紀錄",
        "header": "新增一餐",
        "title": "新增紀錄"
      },
      "set_tracker": {
        "alert": "找不到飲食紀錄。"
      },
      "show": {
        "back_button": "返回飲食紀錄列表",
        "confirm": "您確定嗎？",
        "destroy_button": "刪除此飲食紀錄",
        "edit_button": "編輯此飲食紀錄",
        "header": "顯示飲食紀錄",
        "title": "顯示飲食紀錄"
      },
      "todo": {
        "all_on_today": "在今天頁看全部 ›",
        "ask_html": "隱藏到明天？這些還沒完成的話，明天會再出現。也可以從<b>待辦</b>打開。",
        "ask_short": "隱藏到明天？沒完成的話明天會再出現。",
        "button_count": {
          "one": "%{count} 項待辦",
          "other": "%{count} 項待辦"
        },
        "cancel": "取消",
        "chip": {
          "overdue": "逾期 %{count}",
          "soon": "即將到期 %{count}",
          "soon_short": "即將 %{count}",
          "today": "今天 %{count}"
        },
        "food_left": "剩 %{left}",
        "hide": "隱藏待辦列",
        "hide_today": "今天先隱藏",
        "more_coming": "還有 %{count} 項即將到期",
        "runs_out_on": "%{date} 吃完",
        "runs_out_today": "今天吃完",
        "runs_out_tomorrow": "明天吃完",
        "title": "待辦"
      },
      "tracker": {
        "amount": "份量 (克)",
        "brand": "品牌",
        "come_back_to_eat": "回頭吃罐罐的時間",
        "confirm": "您確定要刪除嗎？",
        "date": "日期",
        "delete": "刪除",
        "description": "描述",
        "edit": "編輯",
        "favorite_score": "喜好分數(參考)",
        "food_type": "食物類型",
        "hungry": "餓了嗎？",
        "left_amount": "剩餘份量 (克)",
        "no_trackers_found": "找不到%{petname}的紀錄。要現在新增嗎？",
        "note": "備註",
        "number": "#",
        "result": "結果",
        "time": "時間",
        "total_ate_amount": "總進食量 (克)",
        "weight": "體重 (公斤)"
      },
      "update": {
        "notice": "飲食紀錄已成功更新。"
      }
    }
  }
};