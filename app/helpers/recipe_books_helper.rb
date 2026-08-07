module RecipeBooksHelper
  # 表紙写真が無い本のタイル。本ごとに絵文字と色を変えて並びを見分けやすくする。
  TILES = [
    [ "📗", "border-olive/30 bg-olive-100" ],
    [ "📙", "border-[#D69A2C] bg-yolk-100" ],
    [ "📕", "border-tomato-200 bg-tomato-50" ],
    [ "📘", "border-paper-400 bg-paper-200" ]
  ].freeze

  def book_tile(recipe_book)
    TILES[recipe_book.id.to_i % TILES.size]
  end
end
