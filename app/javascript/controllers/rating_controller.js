import { Controller } from "@hotwired/stimulus"

// ★をタップして評価を選ぶ。実体は label で包んだ radio button なので、
// JS が無くても選択できる。Stimulus は塗り分けだけを担当する。
export default class extends Controller {
  static targets = ["input", "star"]

  connect() {
    this.paint()
  }

  select() {
    // label のクリックで radio 側は切り替わっているので、描画だけ追従させる
    requestAnimationFrame(() => this.paint())
  }

  paint() {
    const checkedIndex = this.inputTargets.findIndex((input) => input.checked)

    this.starTargets.forEach((star, index) => {
      const filled = checkedIndex >= 0 && index <= checkedIndex
      star.classList.toggle("text-yolk", filled)
      star.classList.toggle("text-paper-400", !filled)
    })
  }
}
