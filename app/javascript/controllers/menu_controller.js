import { Controller } from "@hotwired/stimulus"

// A "More" menu (a <details> with data-menu-target="menu") whose items can open
// a panel elsewhere on the page: data-action="menu#openPanel" with
// data-menu-id-param="<the panel's id>". The menu closes on a click outside it
// or on Escape. When it opens, the list (data-menu-target="list") lines up with
// the button's right edge, or with its left edge if that would push it off the
// left of the screen (on a phone the button sits on the left).
//
// Connects to data-controller="menu"
export default class extends Controller {
  static targets = [ "menu", "list" ]

  connect() {
    this.outside = (event) => {
      if (this.hasMenuTarget && !this.menuTarget.contains(event.target)) this.close()
    }
    this.escape = (event) => { if (event.key === "Escape") this.close() }
    document.addEventListener("click", this.outside)
    document.addEventListener("keydown", this.escape)
  }

  disconnect() {
    document.removeEventListener("click", this.outside)
    document.removeEventListener("keydown", this.escape)
  }

  // The list starts invisible so it never shows in the wrong place for a frame.
  place() {
    if (!this.hasMenuTarget || !this.hasListTarget) return
    const list = this.listTarget
    if (!this.menuTarget.open) return list.classList.add("invisible")
    list.style.left = ""
    list.style.right = ""
    const margin = 8
    const rect = list.getBoundingClientRect()
    if (rect.left < margin) {
      list.style.left = "0"
      list.style.right = "auto"
      const shifted = list.getBoundingClientRect()
      const overflow = shifted.right - (document.documentElement.clientWidth - margin)
      if (overflow > 0) list.style.left = `${-overflow}px`
    }
    list.classList.remove("invisible")
  }

  close() {
    if (this.hasMenuTarget) this.menuTarget.open = false
  }

  openPanel(event) {
    const panel = document.getElementById(event.params.id)
    if (!panel) return
    panel.open = true
    this.close()
    panel.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }

  closePanel(event) {
    document.getElementById(event.params.id)?.removeAttribute("open")
  }
}
