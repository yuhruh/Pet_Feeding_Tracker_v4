import { Controller } from "@hotwired/stimulus"

// The health check form's counts: each section's chip ("· 3/3", hidden at 0) and
// heading ("3 of 3 filled") follow its boxes as you type and after the photo fill.
// A box the photo fill wrote keeps its green outline until you change it.
export const PHOTO_FILLED = ["ring-2", "ring-emerald-500", "!border-emerald-500"]

export default class extends Controller {
  connect() {
    this.recount()
  }

  edited(event) {
    if (!event.target.matches("input")) return
    if (event.isTrusted) event.target.classList.remove(...PHOTO_FILLED)
    this.recount()
  }

  recount() {
    this.element.querySelectorAll("[data-health-form-section]").forEach(section => {
      const name = section.dataset.healthFormSection
      const boxes = [...section.querySelectorAll("input")]
      const filled = boxes.filter(box => box.value.trim() !== "").length
      const chip = this.element.querySelector(`[data-health-form-count="${name}"]`)
      if (chip) chip.textContent = filled > 0 ? ` · ${filled}/${boxes.length}` : ""
      const heading = section.querySelector(`[data-health-form-filled="${name}"]`)
      if (heading) heading.textContent = heading.textContent.replace(/\d+(\D+)\d+/, `${filled}$1${boxes.length}`)
    })
  }
}
