import { Controller } from "@hotwired/stimulus"

// Pet form: the photo picked shows in the round avatar straight away, before saving.
export default class extends Controller {
  static targets = ["input", "image", "placeholder"]

  show() {
    const file = this.inputTarget.files[0]
    if (!file || !file.type.startsWith("image/")) return

    if (this.url) URL.revokeObjectURL(this.url)
    this.url = URL.createObjectURL(file)
    this.imageTarget.src = this.url
    this.imageTarget.hidden = false
    if (this.hasPlaceholderTarget) this.placeholderTarget.hidden = true
  }

  disconnect() {
    if (this.url) URL.revokeObjectURL(this.url)
  }
}
