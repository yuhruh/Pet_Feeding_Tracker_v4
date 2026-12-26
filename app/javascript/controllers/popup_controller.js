import { Controller } from "@hotwired/stimulus"

// Opens a <dialog> by id (popup#open with an id param) and closes it: from its ✕, by a
// tap beside it, or when a form inside it is sent.
export default class extends Controller {
  open({ params: { id } }) {
    document.getElementById(id)?.showModal()
  }

  backdrop(event) {
    if (event.target === this.element) this.element.close()
  }

  close() {
    this.element.close()
  }

  closeNearest() {
    this.element.closest("dialog")?.close()
  }
}
