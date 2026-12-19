import { Controller } from "@hotwired/stimulus"

// The times a cat came back to its bowl, as chips. The hidden field keeps the stored
// form: "10:14, 16:43", or "-" when it didn't come back. Older free-typed values
// ("2:14, 4:11, 6:46,") show as they are, one chip per comma-separated part.
// Times keep the order they happened in, counted from the meal time, so for a 20:39
// meal 08:19 the next morning comes after 23:57.
// The time box starts at the current time. A time only filled in that way is never
// saved by itself: only one the person changed, or added with "Add time".
export default class extends Controller {
  static targets = ["field", "list", "chip", "time", "none"]
  static values = { removeLabel: String }

  connect() {
    this.feedTime = this.element.closest("form")?.querySelector("[name='tracker[feed_time]']")
    this.resort = () => this.sort()
    this.feedTime?.addEventListener("change", this.resort)
    this.sort()
    this.prefill()
    // Back on a page left open: show the time it is now, unless one was typed.
    this.refresh = () => { if (document.visibilityState === "visible") this.prefill() }
    document.addEventListener("visibilitychange", this.refresh)
    // A time picked but not added yet is kept when the meal is saved.
    this.form = this.element.closest("form")
    this.addPending = () => this.addPendingTime()
    this.form?.addEventListener("submit", this.addPending)
  }

  disconnect() {
    this.form?.removeEventListener("submit", this.addPending)
    document.removeEventListener("visibilitychange", this.refresh)
    this.feedTime?.removeEventListener("change", this.resort)
  }

  add(event) {
    event?.preventDefault()
    const time = this.timeTarget.value
    if (!time) return

    const times = this.times().filter((t) => t !== "-")
    if (!times.includes(time)) times.push(time)
    this.touched = false
    this.prefill()
    this.write(this.sorted(times))
  }

  // On saving: adds a time the person picked, not the one filled in for them.
  addPendingTime() {
    if (this.touched) this.add()
  }

  // The person changed the time box.
  touch() {
    this.touched = true
  }

  // The time box shows the time it is now ("19:52"), until the person changes it.
  prefill() {
    if (this.touched) return
    const now = new Date()
    const pad = (n) => String(n).padStart(2, "0")
    this.timeTarget.value = `${pad(now.getHours())}:${pad(now.getMinutes())}`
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
