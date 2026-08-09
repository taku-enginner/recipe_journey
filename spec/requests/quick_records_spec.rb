require "rails_helper"

RSpec.describe "QuickRecords", type: :request do
  let(:user) { create(:user) }
  let!(:book) { create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 4) }

  describe "未認証" do
    it "検索画面はログイン画面にリダイレクトされる" do
      get new_record_path

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    describe "GET /record" do
      it "検索すると本を跨いで結果が本ごとに並ぶ" do
        create(:recipe, recipe_book: book, name: "カルボナーラ")
        other_book = create(:recipe_book, user: user, title: "世界のパスタ")
        create(:recipe, recipe_book: other_book, name: "カルボナーラ風")

        get new_record_path, params: { q: "カルボ" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("至高のパスタ")
        expect(response.body).to include("カルボナーラ")
        expect(response.body).to include("世界のパスタ")
        expect(response.body).to include("カルボナーラ風")
      end

      it "本を跨いで名前で絞り込める" do
        create(:recipe, recipe_book: book, name: "カルボナーラ")
        create(:recipe, recipe_book: book, name: "ペペロンチーノ")

        get new_record_path, params: { q: "カルボ" }

        expect(response.body).to include("カルボナーラ")
        expect(response.body).not_to include("ペペロンチーノ")
      end

      it "検索結果で作った回数と未作成が分かる" do
        cooked = create(:recipe, recipe_book: book, name: "パスタA")
        create_list(:cooking_record, 2, recipe: cooked)
        create(:recipe, recipe_book: book, name: "パスタB")

        get new_record_path, params: { q: "パスタ" }

        expect(response.body).to include("2回")
        expect(response.body).to include("まだ作っていない")
      end

      it "一致しない時は新規登録に誘導する" do
        create(:recipe, recipe_book: book, name: "カルボナーラ")

        get new_record_path, params: { q: "存在しない料理" }

        expect(response.body).to include("見つかりませんでした")
        expect(response.body).to include("新しい料理を登録して記録")
      end

      it "他ユーザーのレシピは出ない" do
        create(:recipe, recipe_book: create(:recipe_book), name: "他人のレシピ")

        get new_record_path

        expect(response.body).not_to include("他人のレシピ")
      end

      # 記録フォームには dishes フレームが無い。target を外さないと
      # レシピをタップした瞬間に Turbo が「Content missing」を出す。
      # 行き先はシートの中なので _top ではなく sheet
      it "一覧のフレームから記録フォームへはシートを差し替える" do
        get new_record_path

        expect(response.body).to match(/<turbo-frame[^>]*id="dishes"[^>]*target="sheet"/)
      end

      describe "よく作る（検索していないときの初期表示）" do
        it "作った回数の多い順に並ぶ" do
          many = create(:recipe, recipe_book: book, name: "よく作るほう")
          few  = create(:recipe, recipe_book: book, name: "たまに作るほう")
          create_list(:cooking_record, 3, recipe: many)
          create(:cooking_record, recipe: few)

          get new_record_path

          expect(response.body).to include("よく作る")
          expect(response.body.index("よく作るほう")).to be < response.body.index("たまに作るほう")
        end

        it "作ったことがないレシピは出ない（手で選ばせない）" do
          create(:recipe, recipe_book: book, name: "まだ作っていないレシピ")

          get new_record_path

          expect(response.body).not_to include("まだ作っていないレシピ")
          expect(response.body).to include("料理名を入力して探すか")
        end

        it "レシピ本が1冊も無いときはフォームに入れず、本の登録に送る" do
          book.destroy!

          get new_record_path

          expect(response.body).to include("まずレシピ本を1冊登録してください")
          expect(response.body).to include(new_recipe_book_path)
        end
      end
    end

    describe "GET /record/new_dish" do
      it "検索語が料理名に引き継がれる" do
        get new_record_dish_path, params: { q: "ボンゴレ" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("ボンゴレ")
      end

      it "本が1冊でも選択欄を出す" do
        get new_record_dish_path

        expect(response.body).to include("cooking_record_recipe_book_id")
        expect(response.body).to include("<select")
        expect(response.body).to include("至高のパスタ")
      end

      it "本が複数なら全部が候補に出る" do
        create(:recipe_book, user: user, title: "世界のパスタ")

        get new_record_dish_path

        expect(response.body).to include("至高のパスタ")
        expect(response.body).to include("世界のパスタ")
      end

      it "他ユーザーの本は候補に出ない" do
        create(:recipe_book, title: "他人のレシピ本")

        get new_record_dish_path

        expect(response.body).not_to include("他人のレシピ本")
      end

      it "本が1冊もないときはフォームを出さずレシピ本の登録に誘導する" do
        book.destroy!

        get new_record_dish_path

        expect(response.body).to include("レシピ本がまだありません")
        expect(response.body).to include("レシピ本を追加")
        expect(response.body).not_to include("記録する")
      end
    end

    describe "POST /record" do
      # 遅延登録なので「作った料理が未登録」が普通の状態。
      # その場合に1画面で登録と記録が両方終わることがこの導線の目的。
      it "未登録の料理を1回の送信で登録して記録できる" do
        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: book.id, recipe_name: "ボンゴレ",
            cooked_at: Date.current, rating: 4
          } }
        }.to change(Recipe, :count).by(1)
         .and change(CookingRecord, :count).by(1)

        recipe = Recipe.last
        expect(recipe.name).to eq("ボンゴレ")
        expect(recipe.recipe_book).to eq(book)
        expect(recipe).to be_cooked
        expect(response).to redirect_to(recipe_book_recipe_path(book, recipe))
      end

      it "同じ名前を打った場合は既存レシピを使い回す" do
        existing = create(:recipe, recipe_book: book, name: "カルボナーラ")

        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: book.id, recipe_name: "カルボナーラ",
            cooked_at: Date.current, rating: 5
          } }
        }.to change(CookingRecord, :count).by(1)
         .and change(Recipe, :count).by(0)

        expect(existing.reload.cooked_count).to eq(1)
      end

      it "前後の空白は落として突き合わせる" do
        existing = create(:recipe, recipe_book: book, name: "カルボナーラ")

        post records_path, params: { cooking_record: {
          recipe_book_id: book.id, recipe_name: "  カルボナーラ  ",
          cooked_at: Date.current, rating: 3
        } }

        expect(Recipe.count).to eq(1)
        expect(existing.reload.cooked_count).to eq(1)
      end

      it "記録すると達成率が上がる" do
        post records_path, params: { cooking_record: {
          recipe_book_id: book.id, recipe_name: "ボンゴレ",
          cooked_at: Date.current, rating: 4
        } }

        expect(book.reload.achievement_rate).to eq(25)
      end

      it "料理名が空なら作られない" do
        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: book.id, recipe_name: "  ",
            cooked_at: Date.current, rating: 4
          } }
        }.to change(Recipe, :count).by(0).and change(CookingRecord, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "評価がないなら作られない（レシピも作らない）" do
        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: book.id, recipe_name: "ボンゴレ",
            cooked_at: Date.current, rating: nil
          } }
        }.to change(CookingRecord, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "レシピ本を選ばないと記録できない" do
        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: "", recipe_name: "ボンゴレ",
            cooked_at: Date.current, rating: 4
          } }
        }.to change(Recipe, :count).by(0).and change(CookingRecord, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("レシピ本")
      end

      it "他ユーザーの本には記録できない" do
        others_book = create(:recipe_book)

        expect {
          post records_path, params: { cooking_record: {
            recipe_book_id: others_book.id, recipe_name: "侵入",
            cooked_at: Date.current, rating: 3
          } }
        }.to change(Recipe, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "写真も一緒に添付できる" do
        file = Rack::Test::UploadedFile.new(file_fixture("dish.png"), "image/png")

        post records_path, params: { cooking_record: {
          recipe_book_id: book.id, recipe_name: "ボンゴレ",
          cooked_at: Date.current, rating: 5, image: file
        } }

        expect(CookingRecord.last.image).to be_attached
      end
    end

    describe "ホームからの導線" do
      it "記録ボタンがある" do
        get root_path

        expect(response.body).to include("作った記録をつける")
        expect(response.body).to include(new_record_path)
      end
    end
  end
end
