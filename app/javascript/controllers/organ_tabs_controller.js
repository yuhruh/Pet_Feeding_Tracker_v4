import { Controller } from "@hotwired/stimulus"

// The health reports page: the anatomy picture's hotspots and the chips pick an organ,
// which shows its panel and marks the chip and hotspot.
export default class extends Controller {
  static targets = ["chip", "spot", "panel"]

  show(event) {
    event.preventDefault()
    const organ = event.currentTarget.dataset.target
    this.panelTargets.forEach(panel => { panel.hidden = panel.dataset.organ !== organ })
    this.chipTargets.forEach(chip => chip.setAttribute("aria-pressed", chip.dataset.target === organ))
    // "All" is the whole cat: no outline for it.
    this.spotTargets.forEach(spot => { spot.dataset.active = organ !== "all" && spot.dataset.target === organ })
  }
}
