import { Controller } from "@hotwired/stimulus"

// フロー画面のシート。✕ だけが出口なのは窮屈なので、背景・グラバー・Escape でも閉じる。
//
// 入力済みでも確認ダイアログは出さない。先に閉じてから「破棄しました / 戻す」の帯で受ける。
// 戻すと、閉じる直前の入力ごと開き直す（URL と入力内容を sessionStorage に預けておく）。
export default class extends Controller {
  static targets = ["closeLink", "form"]
  static STORAGE_KEY = "sheet:discarded"

  connect() {
    // シートを開いている間に背後が動くと「まだそこにいる」感が壊れる
    this.previousOverflow = document.body.style.overflow
    document.body.style.overflow = "hidden"

    this.restore()
  }

  disconnect() {
    document.body.style.overflow = this.previousOverflow
  }

  // 背景そのものを押したときだけ閉じる（シートの中のタップで閉じない）
  close(event) {
    if (event.target !== this.element) return

    this.dismiss()
  }

  dismiss() {
    if (this.dirty) this.remember()

    this.closeLinkTarget.click()
  }

  // 閉じたあとの画面で帯を出す。Turbo の遷移が終わってから読む
  static announce() {
    const saved = sessionStorage.getItem(this.STORAGE_KEY)
    if (!saved) return

    sessionStorage.removeItem(this.STORAGE_KEY)
    const { url } = JSON.parse(saved)

    document.dispatchEvent(new CustomEvent("band:show", {
      detail: {
        message: "破棄しました",
        actionLabel: "戻す",
        action: () => {
          sessionStorage.setItem(this.STORAGE_KEY + ":restore", saved)
          window.location.href = url
        }
      }
    }))
  }

  remember() {
    const fields = {}
    new FormData(this.formTarget).forEach((value, key) => {
      if (typeof value === "string") fields[key] = value
    })

    sessionStorage.setItem(
      this.constructor.STORAGE_KEY,
      JSON.stringify({ url: window.location.href, fields })
    )
  }

  // 「戻す」で開き直したときに、閉じる直前の入力を書き戻す
  restore() {
    const key = this.constructor.STORAGE_KEY + ":restore"
    const saved = sessionStorage.getItem(key)
    if (!saved || !this.hasFormTarget) return

    sessionStorage.removeItem(key)
    const { fields } = JSON.parse(saved)

    Object.entries(fields).forEach(([name, value]) => {
      const input = this.formTarget.elements[name]
      if (!input) return

      if (input.type === "radio" || input.type === "checkbox") {
        input.checked = input.value === value
      } else {
        input.value = value
      }
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
  }

  // 何か入力されているか。既定値のままなら破棄しても失うものは無い
  get dirty() {
    if (!this.hasFormTarget) return false

    return Array.from(this.formTarget.elements).some((input) => {
      if (input.type === "hidden" || input.type === "submit") return false
      if (input.type === "radio" || input.type === "checkbox") return input.checked
      return input.value.trim() !== "" && input.value !== input.defaultValue
    })
  }
}
