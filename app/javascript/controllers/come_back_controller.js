import { Controller } from "@hotwired/stimulus"

// The times a cat came back to its bowl, as chips. The hidden field keeps the stored
// form: "10:14, 16:43", or "-" when it didn't come back. Older free-typed values
// ("2:14, 4:11, 6:46,") show as they are, one chip per comma-separated part.
// Times keep the order they happened in, counted from the meal time, so for a 20:39
// meal 08:19 the next morning comes after 23:57.
export default class extends Controller {
  static targets = ["field", "list", "chip", "time", "none"]
  static values = { removeLabel: String }

  connect() {
    this.feedTime = this.element.closest("form")?.querySelector("[name='tracker[feed_time]']")
    this.resort = () => this.sort()
    this.feedTime?.addEventListener("change", this.resort)
    this.sort()
    // A time picked but not added yet is kept when the meal is saved.
    this.form = this.element.closest("form")
    this.addPending = () => this.add()
    this.form?.addEventListener("submit", this.addPending)
  }

  disconnect() {
    this.form?.removeEventListener("submit", this.addPending)
    this.feedTime?.removeEventListener("change", this.resort)
  }

  add(event) {
    event?.preventDefault()
    const time = this.timeTarget.value
    if (!time) return

    const times = this.times().filter((t) => t !== "-")
    if (!times.includes(time)) times.push(time)
    this.timeTarget.value = ""
    this.write(this.sorted(times))
  }

  // Puts the chips in order; the field is only rewritten when the order changes.
  sort() {
    const times = this.times()
    const sorted = this.sorted(times)
    if (sorted.some((time, i) => time !== times[i])) this.write(sorted)
    else this.render()
  }

  sorted(times) {
    return [...times].sort((a, b) => this.sinceMeal(a) - this.sinceMeal(b))
  }

  // Minutes after the meal time, wrapping past midnight; the clock order without one.
  sinceMeal(time) {
    const minutes = this.minutes(time)
    const meal = this.minutes(this.feedTime?.value || "")
    if (!Number.isFinite(minutes) || !Number.isFinite(meal)) return minutes
    return (minutes - meal + 1440) % 1440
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
  // A time field may send seconds ("20:39:00").
  minutes(time) {
    const match = /^(\d{1,2}):(\d{2})(?::\d{2})?$/.exec(time)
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
