require "rails_helper"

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

    it "レシピ詳細に ☆ が出て、押すと ★ になる" do
      get recipe_book_recipe_path(book, recipe)
      expect(response.body).to include("☆")

      post recipe_book_recipe_favorite_path(book, recipe)

      get recipe_book_recipe_path(book, recipe)
      expect(response.body).to include("★")
    end

    it "本の詳細でお気に入りが分かる" do
      create(:favorite, user: user, recipe: recipe)

      get recipe_book_path(book)

      expect(response.body).to include("★")
    end

    it "他ユーザーのレシピはお気に入りにできない" do
      others_book = create(:recipe_book)
      others_recipe = create(:recipe, recipe_book: others_book)

      expect {
        post recipe_book_recipe_favorite_path(others_book, others_recipe)
      }.not_to change(Favorite, :count)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "記録画面の初期表示" do
    before { sign_in(user) }

    it "検索していないときはお気に入りが並ぶ" do
      create(:favorite, user: user, recipe: recipe)
      create(:recipe, recipe_book: book, name: "ペペロンチーノ")

      get new_record_path

      expect(response.body).to include("お気に入り")
      expect(response.body).to include("カルボナーラ")
      expect(response.body).not_to include("ペペロンチーノ")
    end

    it "お気に入りがないときは案内を出す" do
      get new_record_path

      expect(response.body).to include("料理名を入力して探すか")
      expect(response.body).not_to include("カルボナーラ")
    end

    it "検索するとお気に入り以外も対象になる" do
      create(:recipe, recipe_book: book, name: "ペペロンチーノ")

      get new_record_path, params: { q: "ペペ" }

      expect(response.body).to include("ペペロンチーノ")
    end

    it "お気に入りにした順で新しいものが上に出る" do
      older = create(:recipe, recipe_book: book, name: "古いお気に入り")
      create(:favorite, user: user, recipe: older, created_at: 2.days.ago)
      create(:favorite, user: user, recipe: recipe, created_at: 1.hour.ago)

      get new_record_path

      expect(response.body.index("カルボナーラ")).to be < response.body.index("古いお気に入り")
    end
  end
end
