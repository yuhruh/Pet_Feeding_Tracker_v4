import { Controller } from "@hotwired/stimulus"

// The litter record's optional answers: tapping a chosen tile again clears it (a radio
// button can't do that by itself), and "4+" poops opens a box for the exact number.
export default class extends Controller {
  static targets = ["many", "count"]

  connect() {
    this.chosen = {}
    this.element.querySelectorAll("input[type=radio]:checked").forEach(radio => { this.chosen[radio.name] = radio })
    this.showCount()
  }

  toggle({ currentTarget: radio }) {
    if (this.chosen[radio.name] === radio) {
      radio.checked = false
      this.chosen[radio.name] = null
    } else {
      this.chosen[radio.name] = radio
    }
    this.showCount()
  }

  showCount() {
    this.countTarget.disabled = !this.manyTarget.checked
    this.countTarget.classList.toggle("hidden", !this.manyTarget.checked)
  }
}
