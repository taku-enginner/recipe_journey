require "rails_helper"

RSpec.describe "CookingRecords", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user, total_recipes_count: 100) }
  let(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

  describe "未認証" do
    it "記録できない" do
      post recipe_book_recipe_cooking_records_path(book, recipe),
           params: { cooking_record: { cooked_at: Date.current, rating: 3 } }

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    describe "GET new" do
      it "作った日に今日が入っている" do
        get new_recipe_book_recipe_cooking_record_path(book, recipe)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(Date.current.to_s)
      end
    end

    describe "POST" do
      it "作った日と評価だけで記録できる" do
        expect {
          post recipe_book_recipe_cooking_records_path(book, recipe),
               params: { cooking_record: { cooked_at: Date.current, rating: 4 } }
        }.to change(CookingRecord, :count).by(1)

        record = CookingRecord.last
        expect(record.rating).to eq(4)
        expect(record.comment).to be_blank
        expect(response).to redirect_to(recipe_book_recipe_path(book, recipe))
      end

      it "記録するとレシピが作成済みになり達成率が上がる" do
        expect(recipe.reload).not_to be_cooked
        expect(book.reload.achievement_rate).to eq(0)

        post recipe_book_recipe_cooking_records_path(book, recipe),
             params: { cooking_record: { cooked_at: Date.current, rating: 3 } }

        expect(recipe.reload).to be_cooked
        expect(book.reload.achievement_rate).to eq(1)
      end

      it "評価がないと記録されない" do
        expect {
          post recipe_book_recipe_cooking_records_path(book, recipe),
               params: { cooking_record: { cooked_at: Date.current, rating: nil } }
        }.not_to change(CookingRecord, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "未来の日付は弾かれる" do
        expect {
          post recipe_book_recipe_cooking_records_path(book, recipe),
               params: { cooking_record: { cooked_at: Date.current + 1, rating: 3 } }
        }.not_to change(CookingRecord, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "写真を添付できる" do
        file = Rack::Test::UploadedFile.new(file_fixture("dish.png"), "image/png")

        post recipe_book_recipe_cooking_records_path(book, recipe),
             params: { cooking_record: { cooked_at: Date.current, rating: 5, image: file } }

        expect(CookingRecord.last.image).to be_attached
      end
    end

    describe "レシピ詳細での表示" do
      it "履歴と回数・平均評価が出る" do
        create(:cooking_record, :with_notes, recipe: recipe, rating: 3)
        create(:cooking_record, recipe: recipe, rating: 5)

        get recipe_book_recipe_path(book, recipe)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("回作った")
        expect(response.body).to include("少し塩味が強かった")
        expect(recipe.reload.cooked_count).to eq(2)
      end

      it "感想も写真もない記録も日付だけで並ぶ" do
        record = create(:cooking_record, recipe: recipe)

        get recipe_book_recipe_path(book, recipe)

        expect(response.body).to include(I18n.l(record.cooked_at, format: :long))
      end
    end

    describe "フロー画面はシートで見せる" do
      # 階層の移動は「‹」、フローの中断は「✕」と記号を1対1にする。
      # 全部「‹」にすると「やめられる」ことが伝わらない
      it "記録フォームは ✕ で閉じられ、階層の ‹ は出さない" do
        get new_recipe_book_recipe_cooking_record_path(book, recipe)

        expect(response.body).to include("✕")
        expect(response.body).to include("やめる")
        expect(response.body).not_to include("＋ 作った記録を追加")
      end

      # 背後のページを残すため、差し替え先の sheet フレームは
      # レイアウトが常に1つだけ用意する（シート自身の画面では二重にしない）
      it "sheet フレームはページに1つだけ" do
        get new_recipe_book_recipe_cooking_record_path(book, recipe)
        expect(response.body.scan('id="sheet"').size).to eq(1)

        get root_path
        expect(response.body.scan('id="sheet"').size).to eq(1)
      end

      it "シートの中は既定で外に出る（記録後はレシピ詳細に着地する）" do
        get new_recipe_book_recipe_cooking_record_path(book, recipe)

        expect(response.body).to match(/<turbo-frame[^>]*id="sheet"[^>]*target="_top"/)
      end

      it "入口によらず同じ見出しで、今どの料理かはチップが示す" do
        get new_recipe_book_recipe_cooking_record_path(book, recipe)

        expect(response.body).to include("作った記録をつける")
        expect(response.body).to include(recipe.name)
        # 選び直しは新しい画面ではなく記録の起点へ戻す
        expect(response.body).to include(new_record_path)
      end
    end

    describe "本の詳細での分割表示" do
      it "まだ / 作った に分かれる" do
        cooked = create(:recipe, recipe_book: book, name: "ボロネーゼ")
        create(:cooking_record, recipe: cooked)
        create(:recipe, recipe_book: book, name: "ペペロンチーノ")

        get recipe_book_path(book)

        expect(response.body).to include("作った")
        # 旅の残り。ユーザーが選んだ結果ではなく記録が0件の全部なので「まだ」
        expect(response.body).to include(">まだ<")
        expect(response.body).to include("ボロネーゼ")
        expect(response.body).to include("ペペロンチーノ")
        expect(response.body).to include("あと")
      end

      it "全レシピ数が未入力の本では達成率を出さない" do
        no_total = create(:recipe_book, :without_total, user: user)
        r = create(:recipe, recipe_book: no_total)
        create(:cooking_record, recipe: r)

        get recipe_book_path(no_total)

        expect(response.body).to include("品 作った")
        expect(response.body).to include("総品数")
        expect(response.body).not_to match(/あと \d+ 品/)
      end
    end

    describe "更新と削除" do
      let!(:record) { create(:cooking_record, recipe: recipe, rating: 2) }

      it "評価を直せる" do
        patch recipe_book_recipe_cooking_record_path(book, recipe, record),
              params: { cooking_record: { cooked_at: record.cooked_at, rating: 5 } }

        expect(record.reload.rating).to eq(5)
      end

      it "削除すると未作成に戻り達成率も下がる" do
        expect(recipe.reload).to be_cooked

        delete recipe_book_recipe_cooking_record_path(book, recipe, record)

        expect(recipe.reload).not_to be_cooked
        expect(book.reload.achievement_rate).to eq(0)
      end
    end

    describe "他ユーザーのレシピへの記録" do
      let(:others_book) { create(:recipe_book) }
      let(:others_recipe) { create(:recipe, recipe_book: others_book) }

      it "追加できない" do
        expect {
          post recipe_book_recipe_cooking_records_path(others_book, others_recipe),
               params: { cooking_record: { cooked_at: Date.current, rating: 3 } }
        }.not_to change(CookingRecord, :count)

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
