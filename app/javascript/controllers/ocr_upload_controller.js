import { Controller } from "@hotwired/stimulus"
import { PHOTO_FILLED } from "controllers/health_form_controller"

export default class extends Controller {
  static targets = ["fileInput", "loader", "status", "form"]
  static values = {
    petId: String,
    // Limits and messages from GeminiOcrService, rendered by the view
    maxFiles: Number,
    maxFileSize: Number,
    maxTotalSize: Number,
    tooManyMessage: String,
    fileTooLargeMessage: String,
    totalTooLargeMessage: String
  }

  // The same count and size limits the server enforces, checked before uploading so
  // the user doesn't wait for an upload that will be refused. The file type is only
  // checked on the server, from each file's contents.
  limitError(files) {
    if (this.hasMaxFilesValue && files.length > this.maxFilesValue) return this.tooManyMessageValue
    const sizes = Array.from(files, file => file.size)
    if (this.hasMaxFileSizeValue && sizes.some(size => size > this.maxFileSizeValue)) return this.fileTooLargeMessageValue
    if (this.hasMaxTotalSizeValue && sizes.reduce((sum, size) => sum + size, 0) > this.maxTotalSizeValue) return this.totalTooLargeMessageValue
    return null
  }

  upload(event) {
    const files = event.target.files
    if (files.length === 0) return

    const limitError = this.limitError(files)
    if (limitError) {
      this.setStatus(this.element.dataset.ocrUploadStatusErrorValue.replace("%{error}", limitError), "error")
      event.target.value = "" // lets the user choose again, even the same files
      return
    }

    this.showLoader()
    const fileCount = files.length
    
    // Use data attributes for translated strings passed from the view
    const pageWord = fileCount > 1 ? this.element.dataset.ocrUploadPagePluralValue : this.element.dataset.ocrUploadPageSingularValue
    const statusMsg = this.element.dataset.ocrUploadStatusReadingValue.replace("%{count}", fileCount).replace("%{pages}", pageWord)
    
    this.setStatus(statusMsg)

    const formData = new FormData()
    for (let i = 0; i < files.length; i++) {
      formData.append("files[]", files[i])
    }

    // Get CSRF token and current locale from URL or HTML lang attribute
    // Rails omits the CSRF meta tag when forgery protection is off (as in tests),
    // so don't assume it exists: reading .content of null would stop the upload.
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    const currentLocale = document.documentElement.lang || "en"

    fetch(`/pets/${this.petIdValue}/health_checks/extract_data?locale=${currentLocale}`, {
      method: "POST",
      headers: csrfToken ? { "X-CSRF-Token": csrfToken } : {},
      body: formData
    })
    .then(response => response.json())
    .then(data => {
      if (data.error) {
        const errorMsg = this.element.dataset.ocrUploadStatusErrorValue.replace("%{error}", data.error)
        this.setStatus(errorMsg, "error")
      } else {
        const filled = this.fillForm(data)
        if (filled > 0) {
          this.setStatus(this.element.dataset.ocrUploadStatusSuccessValue.replace("%{filled}", filled), "success")
        } else {
          this.setStatus(this.element.dataset.ocrUploadStatusNoneValue, "error")
        }
      }
    })
    .catch(error => {
      console.error("OCR Error:", error)
      this.setStatus(this.element.dataset.ocrUploadStatusFailedValue, "error")
    })
    .finally(() => {
      this.hideLoader()
    })
  }

  // Each value goes into its box (id health_check_<name>), which stays outlined in green
  // until changed; the form then recounts each section. Returns how many were filled.
  fillForm(data) {
    let filled = 0
    Object.entries(data).forEach(([key, value]) => {
      if (value === null || value === undefined || value === "") return
      const element = document.getElementById(`health_check_${key}`)
      if (!element || element.type === "hidden") return

      element.value = value
      element.classList.add(...PHOTO_FILLED)
      filled += 1
    })
    this.dispatch("filled", { detail: { filled } })
    return filled
  }

  showLoader() {
    this.loaderTarget.classList.remove("hidden")
    this.loaderTarget.classList.add("flex")
  }

  hideLoader() {
    this.loaderTarget.classList.add("hidden")
    this.loaderTarget.classList.remove("flex")
  }

  // kind: "reading" (grey), "success" (a green box) or "error" (red).
  setStatus(message, kind = "reading") {
    const looks = {
      reading: "mt-2 px-1 text-sm text-slate-500 dark:text-slate-400",
      success: "mt-2 rounded-xl border border-emerald-300 bg-emerald-50 px-3 py-2 text-sm font-semibold text-emerald-700 dark:border-emerald-700/60 dark:bg-emerald-500/10 dark:text-emerald-300",
      error: "mt-2 rounded-xl border border-red-300 bg-red-50 px-3 py-2 text-sm text-red-700 dark:border-red-700/60 dark:bg-red-500/10 dark:text-red-300"
    }
    this.statusTarget.textContent = message
    this.statusTarget.className = looks[kind] || looks.reading
  }
}
