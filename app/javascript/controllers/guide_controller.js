import { Controller } from "@hotwired/stimulus"

// The guide's hub: the search box filters the topic rows (title, summary and step
// text, data-search), hides a group with none left, and says when nothing matches.
// An old /doc#topic link goes on to that topic's own page.
export default class extends Controller {
  static targets = ["query", "topic", "group", "empty"]

  connect() {
    const id = decodeURIComponent(window.location.hash.slice(1))
    const row = id ? this.topicTargets.find(topic => topic.dataset.topic === id) : null
    const link = row ? row.querySelector("a") : null
    if (link) {
      window.Turbo ? window.Turbo.visit(link.href, { action: "replace" }) : window.location.replace(link.href)
      return
    }
    if (this.hasQueryTarget && this.queryTarget.value) this.filter()
  }

  filter() {
    const words = this.queryTarget.value.toLowerCase().split(/\s+/).filter(Boolean)
    this.topicTargets.forEach(topic => {
      topic.hidden = !words.every(word => topic.dataset.search.includes(word))
    })
    this.groupTargets.forEach(group => {
      group.hidden = group.querySelectorAll("[data-guide-target='topic']:not([hidden])").length === 0
    })
    const none = this.topicTargets.every(topic => topic.hidden)
    this.emptyTarget.textContent = none ? this.emptyTarget.dataset.template.replace("%{query}", this.queryTarget.value.trim()) : ""
    this.emptyTarget.classList.toggle("hidden", !none)
  }
}
