import { Controller } from "@hotwired/stimulus";

// Pet form: the hint under Cat / Dog says what the choice does for the
// monthly food prices, so it follows the picked button.
export default class extends Controller {
  static targets = ["hint"]

  show(event) {
    this.hintTargets.forEach(hint => hint.classList.toggle("hidden", hint.dataset.species !== event.target.value));
  }
}
