import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="collapsible"
// Only toggles .hidden on the content. The open-state styling (header divider, rotated caret)
// is done in CSS from that class: see app/assets/tailwind/application.css.
export default class extends Controller {
  static targets = ["content", "icon", "header"]
  static values = { open: { type: Boolean, default: false } }

  connect() {
    this.contentTarget.classList.toggle("hidden", !this.openValue)
  }

  toggle() {
    this.contentTarget.classList.toggle("hidden")
  }
}
