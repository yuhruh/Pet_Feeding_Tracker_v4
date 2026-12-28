import { Controller } from "@hotwired/stimulus"

// On the public pages, for people not signed in: tells the server the page was opened,
// for the admin's Stats page (PageVisit). Sends the page's name, the site the visitor
// came from (its name only, not the address) and the browser's time zone.
//
// Connects to data-controller="visit"
export default class extends Controller {
  static values = { url: String, page: String }

  connect() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    const body = new FormData()
    body.append("page", this.pageValue)
    body.append("utm", new URLSearchParams(location.search).get("utm_source") || "")
    body.append("referrer", this.referrerHost())
    body.append("time_zone", Intl.DateTimeFormat().resolvedOptions().timeZone || "")
    const token = document.querySelector("meta[name=csrf-token]")?.content
    // A visit that can't be counted never matters to the visitor.
    fetch(this.urlValue, { method: "POST", body, keepalive: true, headers: token ? { "X-CSRF-Token": token } : {} }).catch(() => {})
  }

  referrerHost() {
    try {
      return new URL(document.referrer).hostname
    } catch {
      return ""
    }
  }
}
