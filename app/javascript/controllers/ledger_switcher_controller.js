import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  static values = { url: String }

  connect() {
    this.#boundOutsideClick = this.#handleOutsideClick.bind(this)
    this.#boundKeydown = this.#handleKeydown.bind(this)
    document.addEventListener("click", this.#boundOutsideClick)
    document.addEventListener("keydown", this.#boundKeydown)
  }

  disconnect() {
    document.removeEventListener("click", this.#boundOutsideClick)
    document.removeEventListener("keydown", this.#boundKeydown)
    this.#abortController?.abort()
  }

  async handleToggle() {
    if (!this.element.open) return

    this.#abortController?.abort()
    this.#abortController = new AbortController()

    try {
      const response = await fetch(this.urlValue, {
        headers: { Accept: "text/vnd.turbo-stream.html" },
        credentials: "same-origin",
        signal: this.#abortController.signal
      })

      if (response.ok) {
        const html = await response.text()
        Turbo.renderStreamMessage(html)
      }
    } catch (error) {
      if (error.name !== "AbortError") throw error
    }
  }

  #boundOutsideClick = null
  #boundKeydown = null
  #abortController = null

  #handleOutsideClick(event) {
    if (this.element.open && !this.element.contains(event.target)) {
      this.element.open = false
    }
  }

  #handleKeydown(event) {
    if (event.key === "Escape" && this.element.open) {
      this.element.open = false
    }
  }
}
