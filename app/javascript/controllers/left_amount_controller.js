import { Controller } from "@hotwired/stimulus";

// The edit page's leftover: how much of the bowl was eaten (a bar and "59.8 g eaten · 85%"),
// and no saving while the leftover is more than was served. The served amount can be
// changed under "Edit details", so it is read from that field each time.
export default class extends Controller {
  static targets = ["amount", "leftAmount", "ofServed", "bar", "eaten", "alert", "submitButton"]
  static values = { ofServed: String }

  connect() {
    this.validate()
  }

  validate() {
    const served = this.served
    const raw = this.leftAmountTarget.value
    const left = parseFloat(raw)
    const blank = raw === "" || isNaN(left)
    const valid = blank || (left >= 0 && left <= served)

    this.leftAmountTarget.max = served
    if (this.hasOfServedTarget && this.ofServedValue) {
      this.ofServedTarget.textContent = this.ofServedValue.replace("__AMOUNT__", this.#grams(served))
    }
    this.submitButtonTarget.disabled = !valid
    this.alertTarget.classList.toggle("hidden", valid)
    this.alertTarget.textContent = valid ? "" : I18n.t("javascript.left_amount_controller.greater_than_alert", { amount: this.#grams(served) })

    const show = !blank && valid && served > 0
    const eaten = show ? served - left : 0
    const percent = show ? Math.round((eaten / served) * 100) : 0
    this.barTarget.style.width = `${percent}%`
    this.eatenTarget.textContent = show
      ? I18n.t("javascript.left_amount_controller.eaten", { eaten: this.#grams(eaten), percent })
      : ""
  }

  get served() {
    const value = this.hasAmountTarget ? this.amountTarget.value : this.leftAmountTarget.max
    return parseFloat(value) || 0
  }

  // 59.8, 70 (no needless ".0").
  #grams(value) {
    return String(Math.round(value * 10) / 10)
  }
}
