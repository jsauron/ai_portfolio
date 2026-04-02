import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["toggle", "menu"]

  connect() {
    this.boundEscape = this.onEscape.bind(this)
    this.boundTurbo = () => this.forceClose()
    document.addEventListener("turbo:before-visit", this.boundTurbo)
  }

  disconnect() {
    document.removeEventListener("keydown", this.boundEscape)
    document.removeEventListener("turbo:before-visit", this.boundTurbo)
    document.body.classList.remove("nav-menu-open")
  }

  toggle() {
    const open = !this.toggleTarget.classList.contains("is-open")
    this.setOpen(open)
  }

  closeOnLink(event) {
    if (event.target.closest("a")) {
      this.forceClose()
    }
  }

  forceClose() {
    this.setOpen(false)
  }

  setOpen(open) {
    this.toggleTarget.classList.toggle("is-open", open)
    this.menuTarget.classList.toggle("open", open)
    this.toggleTarget.setAttribute("aria-expanded", open ? "true" : "false")
    document.body.classList.toggle("nav-menu-open", open)
    if (open) {
      document.addEventListener("keydown", this.boundEscape)
    } else {
      document.removeEventListener("keydown", this.boundEscape)
    }
  }

  onEscape(event) {
    if (event.key === "Escape") {
      this.forceClose()
    }
  }
}
