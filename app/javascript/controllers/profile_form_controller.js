import { Controller } from "@hotwired/stimulus"

// The profile form's "Current password" box shows only when the server will ask
// for it: a new password typed, or the email changed (UsersController#update).
// A box the server opened (after a refused save) stays open.
export default class extends Controller {
  static targets = ["email", "password", "current"]
  static values = { email: String }

  connect() {
    this.openedByServer = !this.currentTarget.classList.contains("hidden")
  }

  update() {
    const emailChanged = this.emailTarget.value.trim().toLowerCase() !== this.emailValue.trim().toLowerCase()
    const passwordTyped = this.passwordTargets.some(input => input.value !== "")
    this.currentTarget.classList.toggle("hidden", !(this.openedByServer || emailChanged || passwordTyped))
  }
}
