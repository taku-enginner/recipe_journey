import { Controller } from "@hotwired/stimulus"

// 画面下から出す短い帯。確認ダイアログの代わりに使う。
// ダイアログは1タップを2タップに戻すので、先に実行して取り消しで受ける。
//
// どこからでも出せるように document のイベントで受ける。
//   dispatchEvent(new CustomEvent("band:show", {
//     detail: { message: "破棄しました", actionLabel: "戻す", action: () => … }
//   }))
export default class extends Controller {
  static targets = ["message", "action"]
  // 出しっぱなしにすると次の操作の邪魔になる
  static values = { timeout: { type: Number, default: 8000 } }

  connect() {
    this.onShow = (event) => this.show(event.detail)
    document.addEventListener("band:show", this.onShow)
  }

  disconnect() {
    document.removeEventListener("band:show", this.onShow)
    clearTimeout(this.timer)
  }

  show({ message, actionLabel, action }) {
    this.messageTarget.textContent = message
    this.handler = action

    if (actionLabel && action) {
      this.actionTarget.textContent = actionLabel
      this.actionTarget.hidden = false
    } else {
      this.actionTarget.hidden = true
    }

    this.element.hidden = false

    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.hide(), this.timeoutValue)
  }

  hide() {
    this.element.hidden = true
    this.handler = null
  }

  run() {
    const handler = this.handler
    this.hide()
    if (handler) handler()
  }
}
