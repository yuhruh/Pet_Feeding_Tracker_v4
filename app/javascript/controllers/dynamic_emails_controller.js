import { Controller } from "@hotwired/stimulus"

// The vet visit form's "Shared with" list: Add turns the typed address into a row
// (with a hidden field), Remove takes a row away. An address typed but not added
// is still saved, since the box itself is a member_emails[] field.
export default class extends Controller {
  static targets = ["list", "input", "template"]

  add(event) {
    event.preventDefault()
    const email = this.inputTarget.value.trim()
    if (email === "") return
    if (!this.inputTarget.checkValidity()) {
      this.inputTarget.reportValidity()
      return
    }

    const listed = [...this.listTarget.querySelectorAll("input[type=hidden]")].map(field => field.value.toLowerCase())
    if (!listed.includes(email.toLowerCase())) {
      const row = this.templateTarget.content.firstElementChild.cloneNode(true)
      row.querySelector("[data-email]").textContent = email
      row.querySelector("[data-initial]").textContent = email[0].toUpperCase()
      row.querySelector("input[type=hidden]").value = email
      this.listTarget.appendChild(row)
    }
    this.inputTarget.value = ""
    this.inputTarget.focus()
  }

  remove(event) {
    event.preventDefault()
    event.target.closest("li")?.remove()
  }
}
