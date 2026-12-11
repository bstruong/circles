import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["source", "status"]
  static values = { success: { type: String, default: "Copied — paste into Gemini Chat" } }

  async copy() {
    const text = this.sourceTarget.value
    try {
      if (navigator.clipboard?.writeText) await navigator.clipboard.writeText(text)
      else { this.sourceTarget.select(); document.execCommand("copy") }
      if (this.hasStatusTarget) this.statusTarget.textContent = this.successValue
    } catch (_e) {
      if (this.hasStatusTarget) this.statusTarget.textContent = "Copy failed — select manually"
    }
  }
}
