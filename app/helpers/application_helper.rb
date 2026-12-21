module ApplicationHelper
  # Emoji drawn as pictures (144px copies of the big pictures in app/assets/images: kibble,
  # freeze_dried_food, liver, kidney, protein, electrolyte, sugar_fat, CBC, pancreas, red_heart,
  # infections, water_bowl, water_fountain and aji's_cat_health_check); any other emoji stays text. 🩺 is the health check picture only
  # where it goes through here (health check pages, the Health tab, the guide); vet visit pages draw stethoscope_icon and 👥 is shared_icon, both via picture_icon.
  # size: Tailwind height classes; the width follows the picture.
  EMOJI_IMAGES = {
    "🥣" => "kibble_icon.png", "🧊" => "freeze_dried_icon.png", "🟤" => "liver_icon.png", "🫘" => "kidney_icon.png",
    "🥚" => "protein_icon.png", "🧂" => "electrolyte_icon.png", "🍬" => "sugar_fat_icon.png",
    "🩸" => "cbc_icon.png", "🧪" => "pancreas_icon.png", "❤️" => "heart_icon.png", "🩺" => "health_check_icon.png",
    "🦠" => "infections_icon.png", "🥛" => "water_bowl_icon.png", "⛲" => "water_fountain_icon.png"
  }.freeze

  def emoji_icon(emoji, size: "h-[1.15em]")
    image = EMOJI_IMAGES[emoji] or return emoji
    picture_icon(image, size: size)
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
