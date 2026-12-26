import { Controller } from "@hotwired/stimulus"

// The city pop-up (household_cities/_dialog). Buttons anywhere on the page open it with
// city-dialog#open; inside it, typing searches after a short pause, and choosing a city
// or a tap beside the box closes it.
export default class extends Controller {
  static targets = ["search", "results"]

  open() {
    const dialog = document.getElementById("city_dialog")
    if (!dialog) return
    const frame = dialog.querySelector("turbo-frame")
    dialog.querySelector("form#city_search").reset()
    // Not the last search's cities: they would change under the finger when the new list comes.
    frame.innerHTML = dialog.querySelector("template").innerHTML
    frame.removeAttribute("src") // the same address twice would not load again
    frame.src = frame.dataset.url
    dialog.showModal()
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  type(event) {
    if (event.isComposing) return // 注音 or かな still being turned into characters
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.searchTarget.requestSubmit(), 400)
  }

  picked(event) {
    if (event.target !== this.searchTarget && event.detail.success) this.element.close()
  }

  backdrop(event) {
    if (event.target === this.element) this.element.close()
  }
}
