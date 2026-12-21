import { Controller } from "@hotwired/stimulus"

// Copies a value to the clipboard: <button data-controller="copy" data-copy-text-value="…" data-action="copy#copy">
// With a done value, the button's text becomes it. With a "done" target (e.g. a small
// "Copied" badge), that target shows for two seconds instead.
export default class extends Controller {
  static values = { text: String, done: String }
  static targets = [ "done" ]

  copy(event) {
    event?.preventDefault()
    navigator.clipboard.writeText(this.textValue).then(() => {
      if (this.hasDoneTarget) {
        this.doneTarget.hidden = false
        clearTimeout(this.timer)
        this.timer = setTimeout(() => { this.doneTarget.hidden = true }, 2000)
      } else if (this.hasDoneValue) {
        this.element.textContent = this.doneValue
      }
    })
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
