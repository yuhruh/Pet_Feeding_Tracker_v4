import { Controller } from "@hotwired/stimulus"

// The food bag form's quick sizes: a tap fills in the grams, and the size that
// matches the box is shown pressed.
export default class extends Controller {
  static targets = ["amount", "size"]

  connect() { this.highlight() }

  pick(event) {
    this.amountTarget.value = event.currentTarget.dataset.grams
    this.amountTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  highlight() {
    const grams = Number(this.amountTarget.value)
    this.sizeTargets.forEach(size => size.setAttribute("aria-pressed", String(Number(size.dataset.grams) === grams)))
  }
}
