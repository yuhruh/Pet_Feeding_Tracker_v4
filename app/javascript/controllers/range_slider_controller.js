import { Controller } from "@hotwired/stimulus"

// Two handles on one line for a range of temperatures (trackers/_temperature_range).
// They stay in order and between from and to (the rest belongs to the other side); the
// button says the range and how many days have it, from days: { degree: count }.
export default class extends Controller {
  static targets = ["low", "high", "lowLabel", "highLabel", "bar", "blocked", "value", "submit"]
  static values = { min: Number, max: Number, from: Number, to: Number, days: Object, one: String, other: String }

  connect() {
    this.blockedTarget.style.left = `${this.percent(this.fromValue > this.minValue ? this.minValue : this.toValue + 1)}%`
    this.blockedTarget.style.right = `${100 - this.percent(this.fromValue > this.minValue ? this.fromValue - 1 : this.maxValue)}%`
    this.show()
  }

  move({ target }) {
    const low = target === this.lowTarget
    const smallest = low ? this.fromValue : Number(this.lowTarget.value)
    const biggest = low ? Number(this.highTarget.value) : this.toValue
    target.value = Math.min(Math.max(Number(target.value), smallest), biggest)
    this.show()
  }

  show() {
    const low = Number(this.lowTarget.value), high = Number(this.highTarget.value)
    this.lowLabelTarget.textContent = `${low}°`
    this.highLabelTarget.textContent = `${high}°`
    // Numbers of close handles move apart instead of covering each other.
    const gap = this.percent(high) - this.percent(low)
    const apart = Math.max(0, 12 - gap) / 2
    this.lowLabelTarget.style.left = `${this.percent(low) - apart}%`
    this.highLabelTarget.style.left = `${this.percent(high) + apart}%`
    this.barTarget.style.left = `${this.percent(low)}%`
    this.barTarget.style.right = `${100 - this.percent(high)}%`
    // Both handles at the hot end: the lower one must stay on top to be moved back.
    this.lowTarget.style.zIndex = low > (this.minValue + this.maxValue) / 2 ? 2 : 1

    let days = 0
    for (let degree = low; degree <= high; degree++) days += this.daysValue[degree] || 0
    this.valueTarget.value = `${low}..${high}`
    this.submitTarget.disabled = days === 0
    this.submitTarget.textContent = (days === 1 ? this.oneValue : this.otherValue)
      .replace("%{range}", low === high ? `${low}°` : `${low}–${high}°`).replace("%{count}", days.toLocaleString())
  }

  percent(degree) {
    return ((degree - this.minValue) / Math.max(1, this.maxValue - this.minValue)) * 100
  }
}
