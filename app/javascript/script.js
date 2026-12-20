// --- Click handling ---
// One listener on the document, added once when this module loads, handles
// every click below. Listeners added to elements on turbo:load would pile up on
// pages that morph (Today, a viewer's page): morphing keeps the elements and
// fires turbo:load again, so after a refresh each click ran twice, and a menu
// or the dark mode switch toggled open and shut again at once.
// Menus: the top bar's drop-downs and the phone's sheets (layouts/nav) are .menu
// elements, opened by the .btn whose data-target names them.

const toggleTheme = () => {
  const themeToggleDarkIcon = document.getElementById('theme-toggle-dark-icon');
  const themeToggleLightIcon = document.getElementById('theme-toggle-light-icon');
  if (themeToggleDarkIcon) themeToggleDarkIcon.classList.toggle('hidden');
  if (themeToggleLightIcon) themeToggleLightIcon.classList.toggle('hidden');
  const dark = !document.documentElement.classList.contains('dark');
  document.documentElement.classList.toggle('dark', dark);
  localStorage.setItem('color-theme', dark ? 'dark' : 'light');
};

const showTab = (target) => {
  document.querySelectorAll('.tab').forEach(tab => {
    if (tab.children[0]) {
      tab.children[0].classList.remove('border-softRed', 'border-b-4', 'md:border-b-0');
    }
  });
  document.querySelectorAll('.panel').forEach(panel => panel.classList.add('hidden'));
  target.classList.add('border-softRed', 'border-b-4');
  const panelString = target.getAttribute('data-target');
  const panelContainer = document.getElementById('panels');
  if (panelContainer && panelString) {
    const targetPanel = panelContainer.getElementsByClassName(panelString)[0];
    if (targetPanel) targetPanel.classList.remove('hidden');
  }
};

const handleClick = (event) => {
  const dropdownMenus = document.querySelectorAll('.menu');

  // A dropdown button opens its menu and closes the others.
  const dropdownButton = event.target.closest('.btn[data-target]');
  if (dropdownButton) {
    event.preventDefault();
    const targetMenuId = dropdownButton.dataset.target;
    dropdownMenus.forEach(menu => {
      if (menu.id !== targetMenuId) menu.classList.add('hidden');
    });
    const targetMenu = document.getElementById(targetMenuId);
    if (targetMenu) targetMenu.classList.toggle('hidden');
    return;
  }

  const themeToggleBtn = document.getElementById('theme-toggle');
  if (themeToggleBtn && themeToggleBtn.contains(event.target)) {
    event.preventDefault();
    toggleTheme();
    return;
  }

  // A sheet's dimmed backdrop closes it.
  if (event.target.closest('[data-menu-close]')) {
    dropdownMenus.forEach(menu => menu.classList.add('hidden'));
    return;
  }

  // A link in a menu or sheet closes it (a page that morphs in place would keep it open).
  if (event.target.closest('.menu a')) {
    dropdownMenus.forEach(menu => menu.classList.add('hidden'));
    return;
  }

  const tab = event.target.closest('.tab');
  if (tab) showTab(event.target.closest('[data-target]') || tab);

  // A click outside every menu closes them.
  const isClickInsideDropdownMenu = Array.from(dropdownMenus).some(menu => menu.contains(event.target));
  if (!isClickInsideDropdownMenu) {
    dropdownMenus.forEach(menu => menu.classList.add('hidden'));
  }
};

// Remove existing global listeners to avoid duplicates (though they are only added once outside turbo:load)
document.removeEventListener('click', handleClick);
document.addEventListener('click', handleClick);

// A page that morphs when someone else records care (Today, a viewer's page)
// would otherwise reset the menus to the server's classes, closing an open one
// under the reader's pointer.
document.addEventListener('turbo:before-morph-attribute', (event) => {
  const element = event.target;
  if (event.detail.attributeName === 'class' && element.matches('.menu')) {
    event.preventDefault();
  }
});

// Close the menus before Turbo caches the page, so Back doesn't show one open.
document.addEventListener('turbo:before-cache', () => {
  document.querySelectorAll('.menu').forEach(menu => menu.classList.add('hidden'));
});

// Runs on every turbo:load, so it only sets things up; clicks are handled above.
const initializeNavigation = () => {
  // --- Dark/Light Mode ---
  const themeToggleDarkIcon = document.getElementById('theme-toggle-dark-icon');
  const themeToggleLightIcon = document.getElementById('theme-toggle-light-icon');
  if (localStorage.getItem('color-theme') === 'dark' || (!('color-theme' in localStorage) && window.matchMedia('(prefers-color-scheme: dark)').matches)) {
    document.documentElement.classList.add('dark');
    if (themeToggleLightIcon) themeToggleLightIcon.classList.remove('hidden');
    if (themeToggleDarkIcon) themeToggleDarkIcon.classList.add('hidden');
  } else {
    document.documentElement.classList.remove('dark');
    if (themeToggleDarkIcon) themeToggleDarkIcon.classList.remove('hidden');
    if (themeToggleLightIcon) themeToggleLightIcon.classList.add('hidden');
  }
};

document.addEventListener("turbo:load", initializeNavigation);
