import { Controller } from "@hotwired/stimulus"

// A notice or alert strip under the top bar that goes away by itself: it fades,
// then folds up so the page slides back. The mouse over it, or keyboard focus in
// it, pauses the countdown. With "reduce motion" on, it just disappears.
//
//   <div data-controller="flash" data-flash-delay-value="3000"
//        data-action="mouseenter->flash#pause mouseleave->flash#resume focusin->flash#pause focusout->flash#resume">
export default class extends Controller {
  static values = { delay: { type: Number, default: 3000 } }

  connect() {
    this.resume()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  pause() {
    clearTimeout(this.timer)
  }

  resume() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.hide(), this.delayValue)
  }

  hide() {
    const el = this.element
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return el.remove()

    el.style.maxHeight = `${el.scrollHeight}px`
    el.style.overflow = "hidden"
    el.style.transition = "opacity 300ms ease-in, max-height 250ms ease-in 300ms, padding 250ms ease-in 300ms"
    requestAnimationFrame(() => {
      el.style.opacity = "0"
      el.style.maxHeight = "0"
      el.style.paddingTop = "0"
      el.style.paddingBottom = "0"
    })
    setTimeout(() => el.remove(), 600)
  }
}
