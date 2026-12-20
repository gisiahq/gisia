import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['preview', 'swatch']

  connect() {
    const color = this.element.querySelector('input[type="text"]').value
    if (color) {
      this.previewTarget.style.backgroundColor = color
    }
  }

  updatePreview() {
    const color = this.element.querySelector('input[type="text"]').value
    if (/^#[0-9A-F]{6}$/i.test(color)) {
      this.previewTarget.style.backgroundColor = color
    }
  }

  selectColor(event) {
    event.preventDefault()
    const color = event.target.dataset.colorValue
    const input = this.element.querySelector('input[type="text"]')
    input.value = color
    this.previewTarget.style.backgroundColor = color
  }

  // Give every suggested swatch a new random colour; the selected colour is left alone.
  randomize(event) {
    event.preventDefault()
    this.swatchTargets.forEach((swatch) => {
      const color = randomColor()
      swatch.style.backgroundColor = color
      swatch.title = color
      swatch.dataset.colorValue = color
    })
  }
}

// Random hue with fairly high saturation and lightness, so colours look clean rather than muddy.
function randomColor() {
  const h = Math.floor(Math.random() * 360)
  const s = 65 + Math.random() * 25
  const l = 55 + Math.random() * 13
  const f = (n) => {
    const k = (n + h / 30) % 12
    const a = (s / 100) * Math.min(l / 100, 1 - l / 100)
    const c = l / 100 - a * Math.max(-1, Math.min(k - 3, 9 - k, 1))
    return Math.round(c * 255).toString(16).padStart(2, '0')
  }
  return `#${f(0)}${f(8)}${f(4)}`.toUpperCase()
}
