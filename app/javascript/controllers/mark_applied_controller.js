import { Controller } from "@hotwired/stimulus"

// Opens Mark applied <dialog>; Confirm enabled when resume select or file is set.
export default class extends Controller {
  static targets = ["dialog", "resume", "resumeFile", "confirm"]

  open(event) {
    event.preventDefault()
    this.syncConfirm()
    this.dialogTarget.showModal()
  }

  close() {
    this.dialogTarget.close()
  }

  syncConfirm() {
    if (!this.hasConfirmTarget) return
    const fromSelect = this.hasResumeTarget && this.resumeTarget.value
    const fromFile = this.hasResumeFileTarget && this.resumeFileTarget.files?.length
    this.confirmTarget.disabled = !(fromSelect || fromFile)
  }
}
