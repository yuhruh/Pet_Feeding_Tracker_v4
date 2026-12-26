import { Controller } from "@hotwired/stimulus"

// Opens a <dialog> by id (popup#open with an id param) and closes it: from its ✕, by a
// tap beside it, or when a form inside it is sent. With auto, it opens by itself.
export default class extends Controller {
  static values = { auto: Boolean }

  connect() {
    if (this.autoValue && !this.element.open) this.element.showModal()
  }

  open({ params: { id } }) {
    document.getElementById(id)?.showModal()
  }

  backdrop(event) {
    if (event.target === this.element) this.element.close()
  }

  close() {
    this.element.close()
  }

  // ✕ on a message that is said once.
  dismiss({ params: { id } }) {
    document.getElementById(id)?.remove()
  }

  closeNearest() {
    this.element.closest("dialog")?.close()
  }
}
