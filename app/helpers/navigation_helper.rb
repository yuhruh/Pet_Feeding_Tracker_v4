# The navigation. Wide screens: a top bar with five sections (Today, Trackers,
# Dry food, Health, Vet visits) and an account menu. Phones (below the nav
# breakpoint) and the Android app: a tab bar at the bottom (Today, Trackers,
# Food, Health, More), where More holds Vet visits and the account. A section
# for one cat links straight to that cat's page; for several it asks which cat.
module NavigationHelper
  NAV_LINK = "inline-flex items-center gap-1.5 whitespace-nowrap rounded-lg px-3 py-1.5 text-sm font-medium cursor-pointer"
  NAV_IDLE = "text-slate-600 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800"
  NAV_ACTIVE = "bg-slate-900 text-white dark:bg-white dark:text-slate-900"
  NAV_MENU = "menu absolute hidden top-full z-20 mt-2 w-64 overflow-hidden rounded-2xl border border-slate-200 bg-white py-1 " \
             "text-slate-900 shadow-lg dark:border-slate-700 dark:bg-slate-800 dark:text-slate-100"
  NAV_ITEM = "flex w-full items-center gap-3 px-4 py-2 text-left text-sm hover:bg-slate-50 dark:hover:bg-slate-700/50"
  NAV_HEADING = "px-4 pt-2 pb-1 text-[11px] uppercase tracking-wide text-slate-500 dark:text-slate-400"
  NAV_DIVIDER = "my-1 border-t border-slate-200 dark:border-slate-700"

  # The pages each section covers, by controller, to show where the reader is.
  NAV_SECTIONS = {
    today: %w[today],
    trackers: %w[trackers kibble_prices],
    food: %w[dry_foods],
    health: %w[health_checks],
    vet_visits: %w[vet_visits]
  }.freeze

  # Phone tab bar: the pages under More (vet visits and the account's pages).
  MORE_CONTROLLERS = %w[
    vet_visits users pets households household_members household_invitations household_memberships care_records
    care_spots ownership_transfers ownership_transfer_offers viewer_links pet_shares reminder_settings
    reminder_channels sign_in_methods drive_backups medications pages stats weigh_reminders
  ].freeze

  TAB = "flex min-w-0 flex-1 flex-col items-center justify-center gap-0.5 text-[11px] font-medium cursor-pointer"

  def nav_tab_class(section)
    active = section == :more ? MORE_CONTROLLERS.include?(controller_name) : nav_active?(section)
    "#{TAB} #{active ? 'text-slate-900 dark:text-white' : 'text-slate-500 dark:text-slate-400'}"
  end

  def nav_tab_icon_class(section)
    active = section == :more ? MORE_CONTROLLERS.include?(controller_name) : nav_active?(section)
    "grid h-7 w-12 place-items-center rounded-full text-lg #{'bg-slate-200 dark:bg-slate-700' if active}"
  end

  def nav_link_class(section)
    "#{NAV_LINK} #{nav_active?(section) ? NAV_ACTIVE : NAV_IDLE}"
  end

  def nav_active?(section)
    NAV_SECTIONS.fetch(section).include?(controller_name)
  end

  def nav_current(section)
    nav_active?(section) ? "page" : nil
  end

  def nav_pet_name(pet)
    pet.petname.split(" ").map(&:capitalize).join(" ")
  end

  # [pet, note] pairs for a section's menu: the reader's own cats first, then the
  # ones they help with or that were shared with them.
  def nav_pets(section)
    @nav_pets ||= {}
    @nav_pets[section] ||=
      case section
      when :trackers
        others = Current.user.household_memberships.includes(household: :pets).order(:id).flat_map do |membership|
          note = membership.viewer? ? t("layouts.navigation.bar.view_only") : nil
          membership.household.pets.sort_by(&:petname).map { [ it, note ] }
        end
        nav_own_pets.map { [ it, nil ] } + others
      when :health
        nav_own_pets.map { [ it, nil ] }
      when :vet_visits
        shared = Pet.joins(vet_visits: :vet_visit_members).where(vet_visit_members: { user_id: Current.user.id })
                    .where.not(id: nav_own_pets.map(&:id)).distinct
        nav_own_pets.map { [ it, nil ] } + shared.map { [ it, t("layouts.navigation.bar.shared") ] }
      end
  end

  def nav_user_initial
    Current.user.username.to_s.strip[0].to_s.upcase.presence || "?"
  end

  private

  def nav_own_pets
    @nav_own_pets ||= Current.user.owned_pets.to_a
  end
end
