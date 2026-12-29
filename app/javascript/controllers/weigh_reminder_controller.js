import { Controller } from "@hotwired/stimulus"

// The weight reminder's tiles on a pet's page: Weekly, 2 weeks and Monthly save at
// once; Custom opens the line for a number of days, saved with its button.
//
// Connects to data-controller="weigh-reminder"
export default class extends Controller {
  static targets = ["custom", "days"]

  choose({ target }) {
    const custom = target.value === "custom"
    this.customTarget.hidden = !custom
    this.daysTarget.disabled = !custom
    if (custom) this.daysTarget.select()
    else this.element.requestSubmit()
  }
}
