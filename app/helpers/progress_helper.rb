module ProgressHelper
  # 進捗のマス目は 1マス = 1品。30マスに正規化していたのをやめた。
  # 正規化すると「1品作ってもマスが増えない本」ができてしまい、
  # 作った手応えが消える。分母が無い本はスタンプ台紙として、
  # 作った品数ぶんだけ埋めて末尾に破線のマスを置く。

  # 総数が増えるほどマスを小さくして、行数が増えすぎないようにする。
  # 置く場所の幅で最適値が変わるので、呼び出し側から size: で上書きできる。
  LARGE_BOOK = 60
  HUGE_BOOK = 160

  # 分母あり: [埋まったマス数, 空きマス数]。制覇した本は必ず全部埋める
  def progress_cells(recipe_book)
    total = recipe_book.total_recipes_count.to_i
    filled = recipe_book.cooked_recipes_count.clamp(0, total)
    filled = total if recipe_book.completed?

    [ filled, total - filled ]
  end

  # 分母なし: 埋まったマスの数
  def stamp_cells(recipe_book)
    recipe_book.cooked_recipes_count
  end

  # マス1つの一辺(px)。総数から決める
  def progress_cell_size(count)
    if count > HUGE_BOOK
      6
    elsif count > LARGE_BOOK
      9
    else
      13
    end
  end
end
