module ProgressHelper
  # 進捗のマス目。分母がある本は 30 マスに正規化して塗り分け、
  # 分母が未入力の本は「スタンプ台紙」として作った品数ぶんだけ埋める。
  TOTAL_CELLS = 30

  # 分母あり: [埋まったマス数, 空きマス数]
  def progress_cells(recipe_book)
    rate = recipe_book.achievement_rate
    filled = (rate * TOTAL_CELLS / 100.0).round
    filled = TOTAL_CELLS if recipe_book.completed?
    filled = filled.clamp(0, TOTAL_CELLS)

    [ filled, TOTAL_CELLS - filled ]
  end

  # 分母なし: 埋まったマスの数。多すぎる場合は 1 行に収める
  def stamp_cells(recipe_book)
    recipe_book.cooked_recipes_count.clamp(0, TOTAL_CELLS)
  end
end
