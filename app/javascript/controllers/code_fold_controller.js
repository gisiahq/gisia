import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["copyTemplate"]
  static values = { maxLines: { type: Number, default: 15 } }

  connect() {
    this.element.querySelectorAll(".markdown pre").forEach((pre) => {
      this.wrap(pre)
      this.foldIfLong(pre)
    })
  }

  toggle(event) {
    const header = event.target.closest(".code-fold-header")
    const pre = header ? header.previousElementSibling : event.target.closest("pre.code-collapsed")
    if (!pre || !this.element.contains(pre)) return
    pre.classList.toggle("code-collapsed")
  }

  copy(event) {
    const button = event.currentTarget
    const pre = button.closest(".code-block")?.querySelector("pre")
    if (!pre) return
    const text = (pre.querySelector("code") || pre).textContent
    const done = () => this.showCopied(button)

    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(done)
    } else {
      const textarea = document.createElement("textarea")
      textarea.value = text
      textarea.style.position = "fixed"
      textarea.style.opacity = "0"
      document.body.appendChild(textarea)
      textarea.focus()
      textarea.select()
      document.execCommand("copy")
      document.body.removeChild(textarea)
      done()
    }
  }

  showCopied(button) {
    button.classList.add("code-copied")
    clearTimeout(button._copiedTimer)
    button._copiedTimer = setTimeout(() => button.classList.remove("code-copied"), 1200)
  }

  wrap(pre) {
    if (!this.hasCopyTemplateTarget || pre.parentElement.classList.contains("code-block")) return
    const block = document.createElement("div")
    block.className = "code-block"
    pre.parentNode.insertBefore(block, pre)
    block.appendChild(pre)
    block.appendChild(this.copyTemplateTarget.content.firstElementChild.cloneNode(true))
  }

  foldIfLong(pre) {
    const lines = (pre.querySelector("code") || pre).textContent.replace(/\n+$/, "").split("\n").length
    if (lines <= this.maxLinesValue) return
    const label = this.hasCopyTemplateTarget ? this.copyTemplateTarget.dataset.moreLines : "%{count} more lines"
    pre.dataset.foldLabel = label.replace("%{count}", lines - 1)
    pre.classList.add("code-collapsed")
    if (!pre.parentElement.classList.contains("code-block")) return
    const header = document.createElement("div")
    header.className = "code-fold-header"
    pre.after(header)
  }
}
