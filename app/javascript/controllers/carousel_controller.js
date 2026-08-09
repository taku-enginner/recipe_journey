import { Controller } from "@hotwired/stimulus"

// 一定間隔で次のカードへスクロールする。
// 自動で動くものは、止まる条件のほうが設計の本体なので4つ入れてある。
//   - 指で触っている間（離してから RESUME_DELAY 後に再開）
//   - タブが裏に回っている間
//   - prefers-reduced-motion のとき（そもそも自動再生しない）
//   - ★を押して記録した直後（祝っている最中に次へ流れると意味が消える）
export default class extends Controller {
  static targets = ["track", "slide", "dots"]
  static values = { interval: { type: Number, default: 4000 } }

  // 指を離してから再開するまで。すぐ動き出すと読んでいる途中で流れる
  static RESUME_DELAY = 6000

  connect() {
    this.index = 0
    this.paused = false

    this.onPointerDown = () => this.pause()
    this.onPointerUp = () => this.resumeLater()
    this.onScroll = () => this.syncDots()
    this.onVisibilityChange = () => this.syncDots()

    this.trackTarget.addEventListener("pointerdown", this.onPointerDown)
    this.trackTarget.addEventListener("wheel", this.onPointerDown, { passive: true })
    this.trackTarget.addEventListener("scroll", this.onScroll, { passive: true })
    document.addEventListener("visibilitychange", this.onVisibilityChange)
    addEventListener("pointerup", this.onPointerUp)

    this.start()
  }

  disconnect() {
    this.stop()
    clearTimeout(this.resumeTimer)
    this.trackTarget.removeEventListener("pointerdown", this.onPointerDown)
    this.trackTarget.removeEventListener("wheel", this.onPointerDown)
    this.trackTarget.removeEventListener("scroll", this.onScroll)
    document.removeEventListener("visibilitychange", this.onVisibilityChange)
    removeEventListener("pointerup", this.onPointerUp)
  }

  start() {
    if (this.slideTargets.length < 2) return
    if (this.reducedMotion) return

    this.stop()
    this.timer = setInterval(() => this.next(), this.intervalValue)
  }

  stop() {
    clearInterval(this.timer)
    this.timer = null
  }

  // 触っている間は止める。以後は resumeLater が呼ばれるまで動かさない
  pause() {
    this.paused = true
    this.stop()
    clearTimeout(this.resumeTimer)
  }

  resumeLater() {
    if (!this.paused) return

    clearTimeout(this.resumeTimer)
    this.resumeTimer = setTimeout(() => {
      this.paused = false
      this.start()
    }, this.constructor.RESUME_DELAY)
  }

  next() {
    if (document.hidden || this.paused) return

    this.index = (this.index + 1) % this.slideTargets.length
    this.scrollToIndex()
  }

  scrollToIndex() {
    const slide = this.slideTargets[this.index]
    if (!slide) return

    this.trackTarget.scrollTo({
      left: slide.offsetLeft - this.trackTarget.offsetLeft,
      behavior: this.reducedMotion ? "auto" : "smooth"
    })
  }

  // 手でスワイプされたときは、現在位置から逆算してドットを合わせる
  syncDots() {
    if (!this.hasDotsTarget) return

    const { scrollLeft } = this.trackTarget
    let nearest = 0
    let shortest = Infinity

    this.slideTargets.forEach((slide, i) => {
      const distance = Math.abs(slide.offsetLeft - this.trackTarget.offsetLeft - scrollLeft)
      if (distance < shortest) {
        shortest = distance
        nearest = i
      }
    })

    this.index = nearest

    Array.from(this.dotsTarget.children).forEach((dot, i) => {
      dot.classList.toggle("w-4", i === nearest)
      dot.classList.toggle("bg-tomato", i === nearest)
      dot.classList.toggle("w-1.5", i !== nearest)
      dot.classList.toggle("bg-paper-400", i !== nearest)
    })
  }

  get reducedMotion() {
    return matchMedia("(prefers-reduced-motion: reduce)").matches
  }
}
