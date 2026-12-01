import { Controller } from "@hotwired/stimulus";

// Restock form: shows the stock the bag will start with, the new bag plus what
// is still left in the old one, as the amounts are typed.
export default class extends Controller {
  static targets = ["newAmount", "keptAmount", "total", "kept", "new"]

  update() {
    const fresh = this.grams(this.newAmountTarget.value);
    const kept = this.grams(this.keptAmountTarget.value);
    this.newTarget.textContent = this.format(fresh);
    this.keptTarget.textContent = this.format(kept);
    this.totalTarget.textContent = this.format(fresh + kept);
  }

  grams(value) {
    const number = parseFloat(value);
    return isNaN(number) || number < 0 ? 0 : number;
  }

  format(number) {
    return String(Math.round(number * 100) / 100);
  }
}
