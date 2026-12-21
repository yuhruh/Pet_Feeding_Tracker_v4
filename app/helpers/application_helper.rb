module ApplicationHelper
  # Emoji drawn as pictures (small copies of kibble.png, freeze_dried_food.png, liver.png,
  # kidney.png, protein.png, electrolyte.png and sugar_fat.png); any other emoji stays text.
  # size: Tailwind height classes; the width follows the picture.
  EMOJI_IMAGES = {
    "🥣" => "kibble_icon.png", "🧊" => "freeze_dried_icon.png", "🟤" => "liver_icon.png", "🫘" => "kidney_icon.png",
    "🥚" => "protein_icon.png", "🧂" => "electrolyte_icon.png", "🍬" => "sugar_fat_icon.png"
  }.freeze

  def emoji_icon(emoji, size: "h-[1.15em]")
    image = EMOJI_IMAGES[emoji] or return emoji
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
