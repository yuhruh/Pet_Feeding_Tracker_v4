import { Controller } from "@hotwired/stimulus"

// The times a cat came back to its bowl, as chips. The hidden field keeps the stored
// form: "10:14, 16:43", or "-" when it didn't come back. Older free-typed values
// ("2:14, 4:11, 6:46,") show as they are, one chip per comma-separated part.
export default class extends Controller {
  static targets = ["field", "list", "chip", "time", "none"]
  static values = { removeLabel: String }

  connect() {
    this.render()
    // A time picked but not added yet is kept when the meal is saved.
    this.form = this.element.closest("form")
    this.addPending = () => this.add()
    this.form?.addEventListener("submit", this.addPending)
  }

  disconnect() {
    this.form?.removeEventListener("submit", this.addPending)
  }

  add(event) {
    event?.preventDefault()
    const time = this.timeTarget.value
    if (!time) return

    const times = this.times().filter((t) => t !== "-")
    if (!times.includes(time)) times.push(time)
    times.sort((a, b) => this.minutes(a) - this.minutes(b))
    this.timeTarget.value = ""
    this.write(times)
  }

  remove(event) {
    const time = event.currentTarget.closest("[data-chip]").dataset.chip
    this.write(this.times().filter((t) => t !== time))
  }

  toggleNone() {
    this.write(this.fieldTarget.value.trim() === "-" ? [] : ["-"])
  }

  times() {
    return this.fieldTarget.value.split(",").map((t) => t.trim()).filter(Boolean)
  }

  // "9:05" and "09:05" sort alike; anything that isn't a time goes last.
  minutes(time) {
    const match = /^(\d{1,2}):(\d{2})$/.exec(time)
    return match ? Number(match[1]) * 60 + Number(match[2]) : Infinity
  }

  write(times) {
    this.fieldTarget.value = times.join(", ")
    this.render()
  }

  render() {
    const times = this.times()
    const none = times.length === 1 && times[0] === "-"
    this.noneTarget.setAttribute("aria-pressed", String(none))
    this.listTarget.replaceChildren(...(none ? [] : times).map((time) => {
      const chip = this.chipTarget.content.firstElementChild.cloneNode(true)
      chip.dataset.chip = time
      chip.querySelector("[data-time]").textContent = time
      chip.querySelector("button").setAttribute("aria-label", this.removeLabelValue.replace("__TIME__", time))
      return chip
    }))
  }
}
