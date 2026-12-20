import { Controller } from "@hotwired/stimulus"

// The vet visit form's vet list: a past vet, or "Someone else" with a box for the
// name. The box is disabled unless "Someone else" is chosen, so only one name is
// sent. Tapping the chosen row again clears it (a hidden blank field sends "none").
export default class extends Controller {
  static targets = ["other", "panel", "input"]

  connect() {
    this.chosen = this.element.querySelector("input[type=radio]:checked")
    this.sync()
  }

  pick(event) {
    const radio = event.target
    if (radio === this.chosen) {
      radio.checked = false
      this.chosen = null
    } else {
      this.chosen = radio
    }
    this.sync()
    if (this.otherTarget.checked) this.inputTarget.focus()
  }

  sync() {
    const other = this.otherTarget.checked
    this.panelTarget.hidden = !other
    this.inputTarget.disabled = !other
  }
}
