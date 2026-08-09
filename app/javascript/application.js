// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import SheetController from "controllers/sheet_controller"

// シートを破棄して閉じたことは、閉じたあとの画面で伝える。
// シート自身はもう居ないので、遷移が終わったここで拾う。
document.addEventListener("turbo:load", () => SheetController.announce())

// 押したボタンを覚えておく。1タップ記録の★は name/value で評価を送るので、
// submitter を渡さずに再送すると rating が欠けたまま飛ぶ。
document.addEventListener("turbo:submit-start", (event) => {
  event.target.lastSubmitter = event.detail.formSubmission?.submitter
})

// 電波が悪い場所がある。押したのに保存されていないと気づけないので、
// 失敗を握りつぶさずに帯で伝えて、そのまま再送できるようにする。
document.addEventListener("turbo:submit-end", (event) => {
  if (event.detail.success) return

  const form = event.target
  document.dispatchEvent(new CustomEvent("band:show", {
    detail: {
      message: "記録できませんでした",
      actionLabel: "もう一度",
      action: () => form.requestSubmit(form.lastSubmitter)
    }
  }))
})
