import { Controller } from "@hotwired/stimulus"

// Sign-up: ticks "At least N characters" and "Both passwords match" while typing, so a
// mistake shows before the form is sent. The server still checks both.
//
//   <div data-controller="password-checklist" data-password-checklist-minimum-value="8">
//     <input type="password" data-password-checklist-target="password" data-action="input->password-checklist#update">
//     <input type="password" data-password-checklist-target="confirmation" data-action="input->password-checklist#update">
//     <li data-password-checklist-target="length" data-met="false">…</li>
//     <li data-password-checklist-target="match" data-met="false">…</li>
//   </div>
export default class extends Controller {
  static targets = ["password", "confirmation", "length", "match"]
  static values = { minimum: Number }

  connect() {
    this.update()
  }

  update() {
    const password = this.passwordTarget.value
    const confirmation = this.confirmationTarget.value
    this.lengthTarget.dataset.met = String(password.length >= this.minimumValue)
    this.matchTarget.dataset.met = String(confirmation.length > 0 && confirmation === password)
  }
}
