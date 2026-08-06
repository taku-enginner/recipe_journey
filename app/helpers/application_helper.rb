module ApplicationHelper
  LABEL_CLASS = "block text-sm font-medium text-stone-700".freeze

  # 任意項目が混在するフォームで、必須の欄に ＊ を付ける
  def required_label(form, attribute, text)
    form.label attribute, class: LABEL_CLASS do
      safe_join([ text, tag.span("＊", class: "ml-0.5 text-red-500") ])
    end
  end

  def optional_label(form, attribute, text)
    form.label attribute, text, class: LABEL_CLASS
  end
end
