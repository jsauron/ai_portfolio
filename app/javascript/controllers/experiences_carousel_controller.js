import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["viewport", "track", "slide", "dot"]

  connect() {
    this.index = 0
    this.total = this.slideTargets.length
    this.onResize = this.render.bind(this)
    window.addEventListener("resize", this.onResize)
    this.render()
  }

  disconnect() {
    window.removeEventListener("resize", this.onResize)
  }

  next() {
    if (this.total <= 1) return
    this.index = (this.index + 1) % this.total
    this.render()
  }

  previous() {
    if (this.total <= 1) return
    this.index = (this.index - 1 + this.total) % this.total
    this.render()
  }

  goTo(event) {
    const nextIndex = Number(event.currentTarget.dataset.index)
    if (Number.isNaN(nextIndex)) return

    this.index = Math.max(0, Math.min(nextIndex, this.total - 1))
    this.render()
  }

  render() {
    const viewportWidth = this.viewportTarget.clientWidth
    this.slideTargets.forEach((slide) => {
      slide.style.minWidth = `${viewportWidth}px`
    })
    this.trackTarget.style.transform = `translateX(-${this.index * viewportWidth}px)`

    this.dotTargets.forEach((dot, i) => {
      dot.classList.toggle("is-active", i === this.index)
      dot.setAttribute("aria-current", i === this.index ? "true" : "false")
    })
  }
}
