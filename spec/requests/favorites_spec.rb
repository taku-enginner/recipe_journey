require "rails_helper"

# ★を「評価」と「お気に入り」の2つに使うのをやめ、記録の起点は「よく作る」
# （作った回数順・自動）に切り替えた。お気に入りは画面から外したが、
# 登録済みのデータを捨てないためにテーブルと API は残してある。
RSpec.describe "Favorites", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user) }
  let!(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

  describe "未認証" do
    it "お気に入りにできない" do
      post recipe_book_recipe_favorite_path(book, recipe)

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    it "お気に入りにできる" do
      expect {
        post recipe_book_recipe_favorite_path(book, recipe)
      }.to change(Favorite, :count).by(1)

      expect(recipe.reload.favorited_by?(user)).to be true
    end

    it "二重に押しても増えない" do
      post recipe_book_recipe_favorite_path(book, recipe)

      expect {
        post recipe_book_recipe_favorite_path(book, recipe)
      }.not_to change(Favorite, :count)
    end

    it "外せる" do
      create(:favorite, user: user, recipe: recipe)

      expect {
        delete recipe_book_recipe_favorite_path(book, recipe)
      }.to change(Favorite, :count).by(-1)
    end

    it "他ユーザーのレシピはお気に入りにできない" do
      others_book = create(:recipe_book)
      others_recipe = create(:recipe, recipe_book: others_book)

      expect {
        post recipe_book_recipe_favorite_path(others_book, others_recipe)
      }.not_to change(Favorite, :count)

      expect(response).to have_http_status(:not_found)
    end

    describe "画面からは外してある" do
      before { create(:favorite, user: user, recipe: recipe) }

      it "レシピ詳細に ☆/★ のトグルを出さない（★は評価専用）" do
        get recipe_book_recipe_path(book, recipe)

        expect(response.body).not_to include("お気に入りに追加")
        expect(response.body).not_to include("お気に入りから外す")
      end

      it "記録の起点の見出しは「よく作る」で、お気に入りではない" do
        create(:cooking_record, recipe: recipe)

        get new_record_path

        expect(response.body).to include("よく作る")
        expect(response.body).not_to include("お気に入り")
      end
    end
  end
end
