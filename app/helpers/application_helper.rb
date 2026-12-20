module ApplicationHelper
  # 🥣 is drawn as the kibble picture (kibble_icon.png, a small copy of kibble.png); any other
  # emoji stays text. size: Tailwind height classes; the width follows the picture.
  KIBBLE_EMOJI = "🥣".freeze

  def emoji_icon(emoji, size: "h-[1.15em]")
    return emoji unless emoji == KIBBLE_EMOJI
    image_tag("kibble_icon.png", alt: "", aria: { hidden: true }, class: "inline-block w-auto align-[-0.2em] #{size}")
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
