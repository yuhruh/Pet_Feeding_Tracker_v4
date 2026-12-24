import { Controller } from "@hotwired/stimulus"

// The food bag form's quick sizes: a tap fills in the grams, and the size that
// matches the box is shown pressed. A "Bought before" chip fills in the whole
// form from an archived bag and remembers it, so saving buys that bag again
// (the server checks the type, brand and food are still the same).
export default class extends Controller {
  static targets = ["amount", "size", "foodType", "brand", "description", "boughtAgain"]

  connect() { this.highlight() }

  pick(event) {
    this.amountTarget.value = event.currentTarget.dataset.grams
    this.amountTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  fill(event) {
    const bag = event.currentTarget.dataset
    this.foodTypeTargets.forEach(radio => { radio.checked = radio.value === bag.foodType })
    this.brandTarget.value = bag.brand
    this.descriptionTarget.value = bag.description
    if (this.hasBoughtAgainTarget) this.boughtAgainTarget.value = bag.bagId
    this.pick(event)
  }

  highlight() {
    const grams = Number(this.amountTarget.value)
    this.sizeTargets.forEach(size => size.setAttribute("aria-pressed", String(Number(size.dataset.grams) === grams)))
  }
}
