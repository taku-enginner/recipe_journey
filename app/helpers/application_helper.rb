module ApplicationHelper
  LABEL_CLASS = "text-xs font-bold tracking-wide text-ink-400".freeze
  FIELD_CLASS = "h-[52px] w-full rounded-xl border border-paper-400 bg-paper-100 px-3.5 text-base text-ink-900 outline-none".freeze
  SUBMIT_CLASS = "h-[58px] w-full rounded-full bg-tomato text-lg font-bold text-white shadow-[0_8px_20px_rgba(193,70,47,0.32)] active:translate-y-px".freeze

  # フラッシュは main の先頭に流れるので、ヘッダー帯に被せる要素は
  # これが真のあいだ被せるのをやめる（メッセージを覆ってしまうため）
  def flash_message?
    notice.present? || alert.present?
  end

  # 任意項目が混在するフォームで、必須の欄に ＊ を付ける
  def required_label(form, attribute, text)
    form.label attribute, class: LABEL_CLASS do
      safe_join([ text, tag.span("＊", class: "ml-0.5 text-tomato") ])
    end
  end

  def optional_label(form, attribute, text)
    form.label attribute, text, class: LABEL_CLASS
  end

  def field_class
    FIELD_CLASS
  end

  def submit_class
    SUBMIT_CLASS
  end
end
