// Live pages (the ones with a <turbo-cable-stream-source>: Trackers, Today, Dry food,
// a viewer's page) refresh in place when someone in the household changes something.
// This file adds three things to Turbo's page refresh:
//
// 1. Catch up. A laptop that slept or lost Wi-Fi misses those messages, so the page
//    also refreshes when it's shown again after a minute away, when the live
//    connection comes back, and when the browser restores it from its back/forward cache.
// 2. Wait while busy. A refresh would wipe what the person is in the middle of: a field
//    they changed, meals ticked for Delete, an open menu. It waits until they're done, then runs.
// 3. Keep what's open. During a live refresh, sections the person opened (<details>)
//    and the to-do list they opened stay open.

const AWAY_MS = 60 * 1000
let pending = false
let live = false   // the current morph comes from a live refresh, not the person's own click
let liveTimer
let hiddenAt = null

const isLivePage = () => document.querySelector("turbo-cable-stream-source") !== null

// Fields the person has been in, with the value each had then. Only a changed field counts
// as busy: a cursor left in the search box must not stop the updates.
const FIELD = "input:not([type=checkbox]):not([type=radio]):not([type=submit]):not([type=button]), textarea, select"
let visited = new Map()
document.addEventListener("focusin", ({ target }) => {
  if (target.matches?.(FIELD) && !visited.has(target)) visited.set(target, target.value)
})

function busy() {
  if (document.activeElement?.matches("select")) return true // its list may be open
  for (const [field, value] of visited) if (field.isConnected && field.value !== value) return true
  if (document.querySelector("input.tracker-checkbox:checked")) return true
  return document.querySelector("details[data-menu-target=menu][open], dialog[open]") !== null
}

function markLive() {
  live = true
  clearTimeout(liveTimer)
  liveTimer = setTimeout(() => { live = false }, 15000)
}

// While an update waits, the page may say so ([data-live-notice], trackers/_header).
function setPending(value) {
  pending = value
  document.querySelectorAll("[data-live-notice]").forEach((notice) => notice.toggleAttribute("data-waiting", pending))
}

// The page is current again: nothing waits and no field is half filled in.
function settled() {
  live = false
  visited = new Map()
  const field = document.activeElement // the cursor stays where it was, with no new focusin
  if (field?.matches(FIELD)) visited.set(field, field.defaultValue ?? field.value)
  setPending(false)
}

// Refresh now, or as soon as the person is done.
function refreshWhenFree() {
  if (!isLivePage()) return
  if (busy()) return setPending(true)
  setPending(false)
  markLive()
  window.Turbo.session.refresh(document.baseURI)
}

// A refresh broadcast from the server: hold it while busy.
document.addEventListener("turbo:before-stream-render", (event) => {
  if (event.target.getAttribute("action") !== "refresh") return
  // This page's own save: Turbo skips it, and it isn't news from another device.
  if (window.Turbo.session.recentRequests.has(event.target.requestId)) return
  if (busy()) {
    event.preventDefault()
    setPending(true)
  } else {
    markLive()
  }
})

// Run a held refresh once the person is done (a field left, a box unticked, a menu shut).
let resumeTimer
function resumeSoon() {
  if (!pending) return
  clearTimeout(resumeTimer)
  resumeTimer = setTimeout(() => { if (pending && !busy()) refreshWhenFree() }, 400)
}
for (const type of ["focusout", "change", "click", "keyup"]) document.addEventListener(type, resumeSoon, true)
document.addEventListener("toggle", resumeSoon, true)

// Keep what the person opened through a live refresh.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (!live) return
  const { attributeName, mutationType } = event.detail
  const element = event.target
  if (attributeName === "open" && mutationType === "remove" && element.matches("details")) event.preventDefault()
  if (element.matches("[data-todo-target]") && (attributeName === "hidden" || attributeName === "aria-pressed")) event.preventDefault()
})

// A message strip ("Deleted. Undo") stays until it fades by itself...
document.addEventListener("turbo:before-morph-element", (event) => {
  if (live && !event.detail.newElement && event.target.matches(".alert-message")) event.preventDefault()
})

// ...and the API key banner, once closed, isn't brought back by an update.
document.addEventListener("turbo:before-render", ({ detail }) => {
  if (live && !document.getElementById("gemini-key-banner")) detail.newBody.querySelector("#gemini-key-banner")?.remove()
})

document.addEventListener("turbo:morph", settled)
document.addEventListener("turbo:load", settled)

// Catch up after being away.
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "hidden") {
    hiddenAt = Date.now()
  } else if (hiddenAt && Date.now() - hiddenAt >= AWAY_MS) {
    hiddenAt = null
    refreshWhenFree()
  }
})
window.addEventListener("pageshow", (event) => { if (event.persisted) refreshWhenFree() })

// The live connection came back after dropping: messages may have been missed.
const dropped = new WeakSet()
new MutationObserver((mutations) => {
  for (const { target } of mutations) {
    if (target.localName !== "turbo-cable-stream-source") continue
    if (!target.hasAttribute("connected")) dropped.add(target)
    else if (dropped.has(target)) { dropped.delete(target); refreshWhenFree() }
  }
}).observe(document.documentElement, { subtree: true, attributes: true, attributeFilter: ["connected"] })
