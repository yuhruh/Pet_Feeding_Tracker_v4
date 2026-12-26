import { Controller } from "@hotwired/stimulus"
import { deviceZone, sameClock } from "clock"

// In the city and time zone pop-ups: before a change to a place whose clock isn't this
// device's, shows the question (weather/confirm) instead of changing at once. The place's
// time zone is the form's data-place-zone, or the zone picked in its select.
export default class extends Controller {
  static targets = ["pick", "question"]
  static values = { url: String }

  check(event) {
    const form = event.target
    if (!form.matches("[data-place-form]")) return
    const fields = new FormData(form)
    const zone = form.dataset.placeZone || fields.get("zone")
    const device = deviceZone()
    if (!device || sameClock(device, zone)) return

    event.preventDefault()
    event.stopImmediatePropagation()
    const url = new URL(this.urlValue, location.href)
    url.searchParams.set("device", device)
    for (const name of ["city", "zone"]) if (fields.get(name)) url.searchParams.set(name, fields.get(name))
    this.questionTarget.src = url
  }

  // The question has arrived: it takes the list's place, unless the pop-up was closed meanwhile.
  ask() {
    if (!this.element.open || !this.questionTarget.querySelector("[data-setting-question]")) return
    this.pickTarget.hidden = true
    this.questionTarget.hidden = false
    this.questionTarget.querySelector("[autofocus]")?.focus()
  }

  // Closed, for whatever reason: next time it starts from the list again.
  reset() {
    this.pickTarget.hidden = false
    this.questionTarget.hidden = true // not emptied: its form may be on its way
    this.questionTarget.removeAttribute("src")
  }
}
