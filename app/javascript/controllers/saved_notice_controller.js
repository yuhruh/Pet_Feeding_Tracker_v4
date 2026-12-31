import { Controller } from "@hotwired/stimulus"

const SHOWN_FOR = 10_000 // as long as Undo works
const EDGE = 80 // the bars at the top and bottom of the screen

// The "✓ Saved" line in the card just tapped on Today. It goes away after 10 seconds
// or with ✕; the mouse or keyboard focus on it pauses that, and opening Change stops it.
// The token is new for each tap or change, so a page morphed in place starts again.
export default class extends Controller {
  static targets = ["toggle", "changes"]
  static values = { token: String, open: Boolean }

  disconnect() {
    clearTimeout(this.timer)
  }

  tokenValueChanged() {
    this.leaving = false
    // Only the newest tap's notice: an earlier one in another card goes.
    document.querySelectorAll("#care_notice").forEach((notice) => notice !== this.element && notice.remove())
    this.resume()
    requestAnimationFrame(() => this.show())
  }

  // Done in the list at the top saves in a card further down: bring it into view.
  show() {
    const card = this.element.closest("li")
    const { top, bottom } = card.getBoundingClientRect()
    if (top >= EDGE && bottom <= window.innerHeight - EDGE) return

    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    card.scrollIntoView({ block: "center", behavior: still ? "auto" : "smooth" })
  }

  pause() {
    clearTimeout(this.timer)
  }

  resume() {
    clearTimeout(this.timer)
    if (this.changesTarget.hidden) this.timer = setTimeout(() => this.close(), SHOWN_FOR)
  }

  toggle() {
    const open = this.changesTarget.hidden
    this.changesTarget.hidden = !open
    this.toggleTarget.setAttribute("aria-expanded", open)
    clearTimeout(this.timer) // closing it again: the time restarts when the mouse or focus leaves
  }

  close() {
    this.element.remove()
  }

  // A tap of the person's own is on its way: the page that comes back decides.
  submitted() {
    this.leaving = true
  }

  // Someone else's change refreshes the page without the notice: it stays.
  keep(event) {
    if (event.target === this.element && !event.detail.newElement && !this.leaving) event.preventDefault()
  }
}
