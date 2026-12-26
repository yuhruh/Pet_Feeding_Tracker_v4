import { Controller } from "@hotwired/stimulus"

// The to-do strip on the Trackers page: a chip (or the To do button) opens its list of
// jobs, tapping it again closes it; ✕ asks "Hide until tomorrow?" before hiding.
export default class extends Controller {
  static targets = ["chip", "panel", "strip", "ask"]

  toggle({ params: { bucket } }) {
    const open = this.panelTargets.find((panel) => !panel.hidden)
    const next = open?.dataset.bucket === bucket ? null : bucket
    this.panelTargets.forEach((panel) => { panel.hidden = panel.dataset.bucket !== next })
    this.chipTargets.forEach((chip) => chip.setAttribute("aria-pressed", chip.dataset.bucket === next))
  }

  ask() {
    this.stripTarget.hidden = true
    this.askTarget.hidden = false
  }

  cancel() {
    this.askTarget.hidden = true
    this.stripTarget.hidden = false
  }
}
