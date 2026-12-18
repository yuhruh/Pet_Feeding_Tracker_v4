import { Controller } from "@hotwired/stimulus"

// A "More" menu (a <details> with data-menu-target="menu") whose items can open
// a panel elsewhere on the page: data-action="menu#openPanel" with
// data-menu-id-param="<the panel's id>". The menu closes on a click outside it
// or on Escape.
//
// Connects to data-controller="menu"
export default class extends Controller {
  static targets = [ "menu" ]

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
