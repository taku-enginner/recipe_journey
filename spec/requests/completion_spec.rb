require "rails_helper"

RSpec.describe "完全制覇", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  def cook_all(book, count)
    count.times do
      recipe = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: recipe)
    end
  end

  describe "本の詳細" do
    it "全品作ると制覇の演出が出る" do
      book = create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 3)
      cook_all(book, 3)

      get recipe_book_path(book)

      expect(response.body).to include("完全制覇")
      expect(response.body).to include("あなたの料理の旅が完了しました")
    end

    it "1品でも残っていれば出ない" do
      book = create(:recipe_book, user: user, total_recipes_count: 3)
      cook_all(book, 2)

      get recipe_book_path(book)

      expect(response.body).not_to include("完全制覇")
      expect(response.body).to include("2 / 3")
      expect(response.body).to include("あと 1 品")
    end

    it "全レシピ数が未入力の本では発火しない" do
      book = create(:recipe_book, :without_total, user: user)
      cook_all(book, 3)

      get recipe_book_path(book)

      expect(response.body).not_to include("完全制覇")
      expect(response.body).to include("3 品作った")
    end

    it "自己申告の全レシピ数より多く作っても制覇扱いになる" do
      book = create(:recipe_book, user: user, total_recipes_count: 2)
      cook_all(book, 3)

      get recipe_book_path(book)

      expect(response.body).to include("完全制覇")
    end
  end

  describe "一覧とホーム" do
    let!(:book) { create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 2) }

    before { cook_all(book, 2) }

    it "レシピ本一覧に制覇バッジが出る" do
      get recipe_books_path

      expect(response.body).to include("制覇")
    end

    it "ホームにも制覇バッジが出る" do
      get root_path

      expect(response.body).to include("制覇")
    end
  end

  describe "制覇の演出画面" do
    it "制覇した本は開ける" do
      book = create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 2)
      cook_all(book, 2)

      get recipe_book_completion_path(book)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("完全制覇")
      expect(response.body).to include("皿")
    end

    it "まだ制覇していない本は詳細に戻す" do
      book = create(:recipe_book, user: user, total_recipes_count: 3)
      cook_all(book, 1)

      get recipe_book_completion_path(book)

      expect(response).to redirect_to(recipe_book_path(book))
    end

    it "他人の本は見られない" do
      book = create(:recipe_book, user: create(:user), total_recipes_count: 1)

      get recipe_book_completion_path(book)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "記録した瞬間のメッセージ" do
    it "制覇した瞬間だけ演出に飛ばす" do
      book = create(:recipe_book, user: user, total_recipes_count: 1)
      recipe = create(:recipe, recipe_book: book)

      post recipe_book_recipe_cooking_records_path(book, recipe),
           params: { cooking_record: { cooked_at: Date.current, rating: 5 } }
      expect(response).to redirect_to(recipe_book_completion_path(book))

      # 制覇済みの本にもう1品足しても演出は繰り返さない
      another = create(:recipe, recipe_book: book)
      post recipe_book_recipe_cooking_records_path(book, another),
           params: { cooking_record: { cooked_at: Date.current, rating: 4 } }
      expect(response).to redirect_to(recipe_book_recipe_path(book, another))
    end

    it "最後の1品を記録すると制覇を知らせる" do
      book = create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 2)
      cook_all(book, 1)
      last_recipe = create(:recipe, recipe_book: book)

      post recipe_book_recipe_cooking_records_path(book, last_recipe),
           params: { cooking_record: { cooked_at: Date.current, rating: 5 } }
      follow_redirect!

      expect(response.body).to include("完全制覇")
    end

    it "1品目のときははじめての1皿と知らせる" do
      book = create(:recipe_book, user: user, total_recipes_count: 10)
      recipe = create(:recipe, recipe_book: book, name: "カルボナーラ")

      post recipe_book_recipe_cooking_records_path(book, recipe),
           params: { cooking_record: { cooked_at: Date.current, rating: 4 } }
      follow_redirect!

      expect(response.body).to include("はじめての1皿")
    end

    it "2回目以降は回数を知らせる" do
      book = create(:recipe_book, user: user, total_recipes_count: 10)
      recipe = create(:recipe, recipe_book: book, name: "カルボナーラ")
      create(:cooking_record, recipe: recipe)

      post recipe_book_recipe_cooking_records_path(book, recipe),
           params: { cooking_record: { cooked_at: Date.current, rating: 4 } }
      follow_redirect!

      expect(response.body).to include("2回目")
    end
  end
end
