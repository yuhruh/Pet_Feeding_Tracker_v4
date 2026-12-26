# Tailwind classes for the grouped "settings list" look (account page, cat profile, cats list):
# settings_class(:group), settings_class(:row), ...
module SettingsListHelper
  SETTINGS_CLASSES = {
    group: "rounded-2xl bg-white dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700 " \
           "divide-y divide-slate-200 dark:divide-slate-700 overflow-hidden",
    # A plain card (no dividers, nothing clipped: chart tooltips and menus may overflow it).
    card: "rounded-2xl bg-white dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700",
    heading: "mt-6 mb-2 px-5 text-xs uppercase tracking-wide text-slate-500 dark:text-slate-400",
    note: "px-5 mt-2 text-xs text-slate-500 dark:text-slate-400",
    muted: "text-slate-500 dark:text-slate-400",
    row: "flex items-center gap-3 px-5 py-3.5",
    row_link: "flex items-center gap-3 px-5 py-3.5 hover:bg-slate-50 dark:hover:bg-slate-700/50",
    button: "shrink-0 rounded-lg border border-slate-300 dark:border-slate-600 px-2.5 py-1 text-sm font-medium " \
            "hover:bg-slate-50 dark:hover:bg-slate-700 cursor-pointer",
    primary: "inline-flex items-center gap-1.5 rounded-lg bg-slate-900 text-white dark:bg-white dark:text-slate-900 " \
             "px-3 py-1.5 text-sm font-medium hover:opacity-90",
    # A text box or select in a settings form; light and dark.
    field: "rounded-lg border border-slate-300 bg-white px-3 py-2 text-base text-slate-900 placeholder:text-slate-400 " \
           "dark:border-slate-600 dark:bg-slate-900/40 dark:text-slate-100 dark:placeholder:text-slate-500",
    # A <dialog>: from the bottom of a phone, in the middle of a computer.
    popup: "mx-auto mb-4 mt-auto w-[calc(100%-2rem)] max-w-md rounded-2xl bg-white p-0 text-slate-900 shadow-xl backdrop:bg-slate-900/50 " \
           "sm:mb-auto dark:bg-slate-800 dark:text-slate-100",
    danger_link: "shrink-0 text-sm text-red-600 dark:text-red-400 hover:underline cursor-pointer",
    danger_row: "w-full flex items-center gap-3 px-5 py-3.5 text-left text-red-600 dark:text-red-400 " \
                "hover:bg-red-50 dark:hover:bg-red-900/20 cursor-pointer"
  }.freeze

  def settings_class(name)
    SETTINGS_CLASSES.fetch(name)
  end
end
