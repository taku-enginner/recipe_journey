import { Controller } from "@hotwired/stimulus"

// 入力が止まってから少し待ってフォームを送る。
// 送信先は Turbo Frame なので結果の一覧だけが差し替わる。
export default class extends Controller {
  static values = { delay: { type: Number, default: 250 } }

  connect() {
    this.timeout = null
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  submit() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.element.requestSubmit(), this.delayValue)
  }
}
