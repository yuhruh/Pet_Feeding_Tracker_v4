import { Controller } from "@hotwired/stimulus"
import { deviceZone, sameClock } from "clock"

// Asks once whether the pet is where this device is, when the device's clock differs from
// the household's (trackers/_trip). "No" is remembered on this device until it is back on
// the household's clock; Esc asks again in a new tab or app start.
const KEPT = "trip.kept", LATER = "trip.later"

export default class extends Controller {
  static targets = ["dialog", "question", "kept"]
  static values = { zone: String, url: String }

  connect() {
    const device = this.device = deviceZone()
    if (!device || sameClock(device, this.zoneValue)) return this.forget()
    if (this.read(localStorage, KEPT) === device || this.read(sessionStorage, LATER) === device) return

    const url = new URL(this.urlValue, location.href)
    url.searchParams.set("zone", device)
    this.questionTarget.src = url
  }

  // The answer came from the server: a question to show, or nothing.
  ask() {
    if (!this.questionTarget.querySelector("[data-trip-question]") || document.querySelector("dialog[open]")) return
    this.dialogTarget.showModal()
  }

  keep() {
    this.write(localStorage, KEPT, this.device)
    this.dialogTarget.close()
    this.keptTarget.hidden = false
  }

  later() {
    this.write(sessionStorage, LATER, this.device)
  }

  switched(event) {
    if (event.detail.success) this.dialogTarget.close()
  }

  forget() {
    try { localStorage.removeItem(KEPT) } catch { /* storage is turned off */ }
  }

  read(storage, key) {
    try { return storage.getItem(key) } catch { return null }
  }

  write(storage, key, value) {
    try { storage.setItem(key, value) } catch { /* storage is turned off: it asks again */ }
  }
}
