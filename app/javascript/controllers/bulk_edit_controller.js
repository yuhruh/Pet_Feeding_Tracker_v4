import { Controller } from "@hotwired/stimulus"

// The vet visits page's "Edit all": swaps every question and answer for a text box
// (editState) and back (viewState); one form saves them all.
export default class extends Controller {
  static targets = ["viewState", "editState"]

  toggleEdit(event) {
    if (event) event.preventDefault()

    this.viewStateTargets.forEach(el => el.classList.toggle("hidden"))
    this.editStateTargets.forEach(el => el.classList.toggle("hidden"))
  }
}
