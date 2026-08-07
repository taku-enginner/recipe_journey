import { Controller } from "@hotwired/stimulus"

// 作った日の選択。カレンダーを開かせずに [今日][昨日] で済ませ、
// それ以外の日だけ date input を使う。値は hidden field に入れて送る。
export default class extends Controller {
  static targets = ["field", "choice", "picker", "pickerButton"]

  connect() {
    this.highlight()
  }

  // [今日] [昨日]
  choose(event) {
    this.fieldTarget.value = event.currentTarget.dataset.dateChoiceValueParam
    this.highlight()
  }

  // 📅 を押したときにピッカーを開く。
  // sr-only の input は label 経由では開かないことがあるので明示的に呼ぶ。
  openPicker() {
    if (typeof this.pickerTarget.showPicker === "function") {
      this.pickerTarget.showPicker()
    } else {
      this.pickerTarget.click()
    }
  }

  // ピッカーで日付が選ばれたとき
  pick() {
    if (!this.pickerTarget.value) return

    this.fieldTarget.value = this.pickerTarget.value
    this.highlight()
  }

  highlight() {
    const current = this.fieldTarget.value
    const presets = this.choiceTargets.map((c) => c.dataset.dateChoiceValueParam)

    this.choiceTargets.forEach((choice) => {
      this.toggleSelected(choice, choice.dataset.dateChoiceValueParam === current)
    })

    // どのプリセットにも当たらない日付なら 📅 を選択状態にする
    if (this.hasPickerButtonTarget) {
      this.toggleSelected(this.pickerButtonTarget, !presets.includes(current))
    }
  }

  toggleSelected(element, selected) {
    element.classList.toggle("bg-ink-800", selected)
    element.classList.toggle("text-paper-50", selected)
    element.classList.toggle("font-bold", selected)
    element.classList.toggle("bg-paper-100", !selected)
    element.classList.toggle("border", !selected)
    element.classList.toggle("border-paper-400", !selected)
    element.classList.toggle("text-ink-400", !selected)
  }
}
