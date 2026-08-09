import { Controller } from "@hotwired/stimulus"

// 作った日の選択。カレンダーを開かせずに [今日][昨日] で済ませ、
// それ以外の日だけ date input を使う。値は hidden field に入れて送る。
export default class extends Controller {
  static targets = ["field", "choice", "picker", "pickerButton", "pickerLabel"]

  connect() {
    this.highlight()
  }

  // [今日] [昨日]
  choose(event) {
    this.fieldTarget.value = event.currentTarget.dataset.dateChoiceValueParam
    this.highlight()
  }

  // 📅 を押したときにピッカーを開く。
  // 触った先は透明な date input なので、スマホはこれ抜きでも開く。
  // デスクトップは入力欄を押しただけでは開かないので showPicker を呼ぶ。
  openPicker() {
    try {
      this.pickerTarget.showPicker?.()
    } catch {
      // すでにネイティブのピッカーが開いている場合。何もしない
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

    // どのプリセットにも当たらない日付なら 📅 を選択状態にして、日付を出す
    const custom = Boolean(current) && !presets.includes(current)

    if (this.hasPickerButtonTarget) {
      this.toggleSelected(this.pickerButtonTarget, custom)
    }

    if (this.hasPickerLabelTarget) {
      this.pickerLabelTarget.textContent = custom ? this.shortDate(current) : "📅"
      this.pickerLabelTarget.classList.toggle("text-[13px]", custom)
      this.pickerLabelTarget.classList.toggle("font-bold", custom)
      this.pickerLabelTarget.classList.toggle("text-[17px]", !custom)
    }
  }

  // "2026-08-02" → "8/2"
  shortDate(value) {
    const [ , month, day ] = value.split("-")
    return `${Number(month)}/${Number(day)}`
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
