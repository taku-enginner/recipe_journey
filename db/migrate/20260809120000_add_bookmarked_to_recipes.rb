# つくりたい（🔖）。★を「評価」と「お気に入り」の2つに使っていたのをやめ、
# 手で付ける印はここに移す。まだ作っていないレシピにだけ意味を持たせる。
class AddBookmarkedToRecipes < ActiveRecord::Migration[8.1]
  def change
    add_column :recipes, :bookmarked, :boolean, null: false, default: false,
               comment: "つくりたい印。まだ作っていない品にだけ意味がある"

    # 本の詳細で「まだ」を 🔖 が上に来る順で引く
    add_index :recipes, [ :recipe_book_id, :bookmarked ]
  end
end
