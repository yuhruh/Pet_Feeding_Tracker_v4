import { Controller } from "@hotwired/stimulus"

// Tap tiles for an optional answer: tapping the chosen tile again clears it
// (a hidden blank field before the tiles then sends "none").
export default class extends Controller {
  connect() {
    this.chosen = this.element.querySelector("input[type=radio]:checked")
  }

  toggle(event) {
    const radio = event.target
    if (radio === this.chosen) {
      radio.checked = false
      this.chosen = null
    } else {
      this.chosen = radio
    }
  }
}
