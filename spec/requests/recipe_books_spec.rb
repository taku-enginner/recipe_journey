require "rails_helper"

RSpec.describe "RecipeBooks", type: :request do
  let(:user) { create(:user) }

  describe "未認証" do
    it "一覧はログイン画面にリダイレクトされる" do
      get recipe_books_path

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    describe "GET /recipe_books" do
      it "自分の本が並ぶ" do
        mine = create(:recipe_book, user: user, title: "至高のパスタ")
        others = create(:recipe_book, title: "他人のレシピ本")

        get recipe_books_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(mine.title)
        expect(response.body).not_to include(others.title)
      end
    end

    describe "一覧の区分" do
      it "旅の途中 / まだ始めていない / 制覇した本 に分かれる" do
        ongoing = create(:recipe_book, user: user, title: "旅の途中の本", total_recipes_count: 10)
        create(:cooking_record, recipe: create(:recipe, recipe_book: ongoing))
        create(:recipe_book, user: user, title: "積んである本", total_recipes_count: 10)
        done = create(:recipe_book, user: user, title: "制覇した本のタイトル", total_recipes_count: 1)
        create(:cooking_record, recipe: create(:recipe, recipe_book: done))

        get recipe_books_path

        expect(response.body).to include("旅の途中")
        expect(response.body).to include("まだ始めていない")
        expect(response.body).to include("制覇した本")
        # 積読は旅の途中と意味が違うので進捗バーを出さない
        expect(response.body.index("旅の途中")).to be < response.body.index("まだ始めていない")
      end

      # 本の詳細には books フレームが無いので、target を外さないと
      # タップした瞬間に Turbo が「Content missing」を出す
      it "一覧のフレームから本の詳細へはフレームの外に出る" do
        create(:recipe_book, user: user)

        get recipe_books_path

        expect(response.body).to include('id="books"')
        expect(response.body).to match(/<turbo-frame[^>]*id="books"[^>]*target="_top"/)
      end

      it "冊数が少ないうちは検索欄を出さない" do
        create(:recipe_book, user: user)

        get recipe_books_path

        expect(response.body).not_to include("本のタイトルで探す")
      end
    end

    describe "各画面が開ける" do
      let!(:book) { create(:recipe_book, user: user) }

      it "詳細" do
        get recipe_book_path(book)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(book.title)
      end

      it "新規作成フォーム" do
        get new_recipe_book_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("旅を始める")
      end

      it "編集フォーム" do
        get edit_recipe_book_path(book)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("更新する")
      end

      it "全レシピ数が未入力の本でも詳細が開ける" do
        no_total = create(:recipe_book, :without_total, user: user)

        get recipe_book_path(no_total)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("総品数")
      end
    end

    describe "POST /recipe_books" do
      it "全レシピ数なしでも作成できる" do
        expect {
          post recipe_books_path, params: { recipe_book: { title: "世界のパスタ" } }
        }.to change(RecipeBook, :count).by(1)

        book = RecipeBook.last
        expect(book.user).to eq(user)
        expect(book.total_recipes_count).to be_nil
        expect(response).to redirect_to(book)
      end

      it "タイトルがないと作成されない" do
        expect {
          post recipe_books_path, params: { recipe_book: { title: "" } }
        }.not_to change(RecipeBook, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    describe "PATCH /recipe_books/:id" do
      it "あとから全レシピ数を入れられる" do
        book = create(:recipe_book, :without_total, user: user)

        patch recipe_book_path(book), params: { recipe_book: { total_recipes_count: 100 } }

        expect(book.reload.total_recipes_count).to eq(100)
        expect(book).to be_progress_available
      end
    end

    describe "DELETE /recipe_books/:id" do
      it "削除できる" do
        book = create(:recipe_book, user: user)

        expect { delete recipe_book_path(book) }.to change(RecipeBook, :count).by(-1)
        expect(response).to redirect_to(recipe_books_path)
      end
    end

    describe "他ユーザーのレシピ本" do
      let(:others_book) { create(:recipe_book, title: "他人のレシピ本") }

      it "表示できない" do
        get recipe_book_path(others_book)

        expect(response).to have_http_status(:not_found)
      end

      it "編集画面を開けない" do
        get edit_recipe_book_path(others_book)

        expect(response).to have_http_status(:not_found)
      end

      it "更新できない" do
        patch recipe_book_path(others_book), params: { recipe_book: { title: "乗っ取り" } }

        expect(response).to have_http_status(:not_found)
        expect(others_book.reload.title).to eq("他人のレシピ本")
      end

      it "削除できない" do
        delete recipe_book_path(others_book)

        expect(response).to have_http_status(:not_found)
        expect(RecipeBook.exists?(others_book.id)).to be true
      end
    end
  end
end
