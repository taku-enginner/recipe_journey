import { Controller } from "@hotwired/stimulus"

// 一定間隔で次のカードへスクロールする。
// 自分で触ったら止める（見ている最中に動くと邪魔なので再開しない）。
export default class extends Controller {
  static values = { interval: { type: Number, default: 4000 } }

  connect() {
    this.index = 0
    if (this.slides.length > 1) this.start()

    this.stop = this.stop.bind(this)
    this.element.addEventListener("pointerdown", this.stop)
    this.element.addEventListener("wheel", this.stop, { passive: true })
  }

  disconnect() {
    this.stop()
    this.element.removeEventListener("pointerdown", this.stop)
    this.element.removeEventListener("wheel", this.stop)
  }

  start() {
    this.timer = setInterval(() => this.next(), this.intervalValue)
  }

  stop() {
    clearInterval(this.timer)
    this.timer = null
  }

  next() {
    if (document.hidden) return

    this.index = (this.index + 1) % this.slides.length
    const slide = this.slides[this.index]

    this.element.scrollTo({ left: slide.offsetLeft - this.element.offsetLeft, behavior: "smooth" })
  }

  get slides() {
    return Array.from(this.element.children)
  }
}
