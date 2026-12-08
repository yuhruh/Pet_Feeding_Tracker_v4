# The shared demo account (User#demo?) shows what it can't do before a visitor
# tries: a Demo bar on every page (shared/_demo_bar) and, in place of each
# action DemoAccountGuard refuses, a greyed button with a lock.
module DemoAccountHelper
  def demo_account?
    authenticated? && Current.user&.demo?
  end

  # A disabled button with a lock and the action's name, and "Not in the demo"
  # under it (note: false leaves the line out, where one note serves several).
  def demo_locked_button(label, note: true, wrapper_class: nil)
    button = tag.button(type: "button", disabled: true,
                        class: "inline-flex items-center justify-center gap-1.5 min-h-10 px-3.5 rounded-xl border-2 border-dashed " \
                               "border-gray-400 bg-gray-100 text-gray-600 text-sm font-semibold cursor-not-allowed " \
                               "dark:bg-gray-700 dark:text-gray-200 dark:border-gray-500") do
      safe_join([ demo_lock_icon, tag.span(label) ])
    end
    tag.span(class: [ "inline-flex flex-col items-center gap-1", wrapper_class ].compact.join(" ")) do
      note ? safe_join([ button, demo_locked_note ]) : button
    end
  end

  # For a small icon action in a table: the lock alone, named for screen readers.
  def demo_locked_icon(label)
    tag.button(type: "button", disabled: true, title: t("demo_account.locked_note"),
               aria: { label: "#{label} (#{t('demo_account.locked_note')})" },
               class: "inline-flex p-1 text-gray-600 cursor-not-allowed") { demo_lock_icon(size: 18) }
  end

  # For an item in a menu: greyed, with the lock and "Not in the demo".
  def demo_locked_menu_item(label, text_class: "text-gray-500")
    tag.button(type: "button", disabled: true,
               class: "flex w-full items-center gap-1.5 px-4 py-2 text-left text-sm cursor-not-allowed #{text_class}") do
      safe_join([ demo_lock_icon, tag.span(label), tag.span("· #{t('demo_account.locked_note')}", class: "text-xs") ])
    end
  end

  def demo_locked_note
    tag.span(t("demo_account.locked_note"), class: "text-xs text-gray-600 dark:text-gray-300")
  end

  private

  def demo_lock_icon(size: 14)
    tag.svg(width: size, height: size, viewBox: "0 0 24 24", fill: "none", stroke: "currentColor",
            "stroke-width": "2.2", "aria-hidden": "true") do
      safe_join([ tag.rect(x: 5, y: 11, width: 14, height: 10, rx: 2), tag.path(d: "M8 11V7a4 4 0 0 1 8 0v4") ])
    end
  end
end
