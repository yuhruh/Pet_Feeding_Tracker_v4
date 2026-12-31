module ApplicationHelper
  # Emoji drawn as pictures (144px copies of the big pictures in app/assets/images: kibble,
  # freeze_dried_food, liver, kidney, protein, electrolyte, sugar_fat, CBC, pancreas, red_heart,
  # infections, water_bowl, water_fountain, toilet, refill, clean, reminder, fed, meds, weight_scale, location_pin, thermometer, cool, warm, timezone, unit, view_change_records, csv_download, handover, invite, timer, sand, note, archive, warning, edit_pencil, vet_and_petpals, the Household app's analytics and aji's_cat_health_check); any other emoji stays text. ＋ is a white plus on a blue circle, drawn for the add buttons. 🩺 is the health check picture only
  # where it goes through here (health check pages, the Health tab, the guide); vet visit pages draw stethoscope_icon and 👥 is shared_icon, both via picture_icon, as is question_icon (the Q of a vet question).
  # size: Tailwind height classes; the width follows the picture.
  EMOJI_IMAGES = {
    "🥣" => "kibble_icon.png", "🧊" => "freeze_dried_icon.png", "🟤" => "liver_icon.png", "🫘" => "kidney_icon.png",
    "🥚" => "protein_icon.png", "🧂" => "electrolyte_icon.png", "🍬" => "sugar_fat_icon.png",
    "🩸" => "cbc_icon.png", "🧪" => "pancreas_icon.png", "❤️" => "heart_icon.png", "🩺" => "pet_health_check_icon.png",
    "🦠" => "infections_icon.png", "🥛" => "water_bowl_icon.png", "⛲" => "water_fountain_icon.png",
    "🚽" => "toilet_icon.png", "💧" => "refill_icon.png", "🧽" => "clean_icon.png", "🔔" => "reminder_icon.png",
    "🍽" => "fed_icon.png", "💊" => "meds_icon.png", "⚖️" => "weight_scale_icon.png", "🥫" => "wet_food_icon.png", "📅" => "calendar_icon.png",
    "📍" => "location_pin_icon.png", "🌡️" => "thermometer_icon.png", "❄️" => "cool_icon.png", "☀️" => "warm_icon.png",
    "🕒" => "timezone_icon.png", "📏" => "unit_icon.png", "📋" => "view_change_records_icon.png", "⬇️" => "csv_download_icon.png",
    "🤝" => "handover_icon.png", "📊" => "analytics_icon.png", "＋" => "plus_icon.png", "✉️" => "invite_icon.png",
    "⏱️" => "timer_icon.png", "⏳" => "sand_icon.png", "📝" => "note_icon.png", "🗄️" => "archive_icon.png",
    "⚠️" => "warning_icon.png", "✏️" => "edit_pencil_icon.png", "👩‍⚕️" => "vet_and_petpals_icon.png"
  }.freeze

  def emoji_icon(emoji, size: "h-[1.15em]")
    image = EMOJI_IMAGES[emoji] or return emoji
    picture_icon(image, size: size)
  end

  # A label from the locale files ("💧 Refilled") with its leading emoji drawn as a picture,
  # when it has one; any other label stays as it is.
  def emoji_label(text)
    emoji, words = text.to_s.split(" ", 2)
    return text unless words && EMOJI_IMAGES.key?(emoji)

    safe_join([ emoji_icon(emoji), " ", words ])
  end

  # A small picture the size of the text around it, for a picture with no emoji of its own.
  def picture_icon(image, size: "h-[1.15em]")
    image_tag(image, alt: "", aria: { hidden: true }, class: "inline-block w-auto align-[-0.2em] #{size}")
  end

  # The link back at the top of a page ("‹ Aji's trackers"), for browsers only: in the
  # Android app the top bar already has a back arrow (or a close button on new and
  # edit pages), so a second one would be drawn. Takes link_to's arguments.
  def web_back_link(*args, **options, &block)
    link_to(*args, **options, &block) unless hotwire_native_app?
  end

  def locale_to_word_flag(locale)
    locales = {
      en: "🇺🇸 English",
      "zh-TW": "🇹🇼 繁體中文",
      "ja": "🇯🇵 日本語"
    }

    locales[locale.to_sym]
  end
end
