import { Controller } from "@hotwired/stimulus"

// Dashboard projects toolbar: dropdowns submit at once (the keyword box is
// debounced by the search controller).
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
