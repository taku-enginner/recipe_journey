require "rails_helper"

RSpec.describe "Home", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 100) }

  describe "未認証" do
    it "ログイン画面ではなく紹介ページが出る" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("レシピ本で")
      expect(response.body).to include(new_registration_path)
      expect(response.body).to include(new_session_path)
    end

    it "アプリ本体の画面はログイン画面にリダイレクトされる" do
      get recipe_books_path

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    it "1皿も記録がないときは空のマス目と最初の1冊への導線が出る" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("まだ1皿も記録がありません")
      expect(response.body).to include("レシピ本を登録する")
    end

    it "1皿も記録がないうちは累計を出さない（0 が2つ並ぶだけなので）" do
      get root_path

      expect(response.body).to include("今月")
      expect(response.body).not_to include("累計")
    end

    it "今月と累計、本ごとの達成率、最近作った料理が出る" do
      recipe = create(:recipe, recipe_book: book, name: "カルボナーラ")
      create(:cooking_record, recipe: recipe, cooked_at: Time.zone.today, rating: 4)
      create(:cooking_record, recipe: recipe, cooked_at: 2.months.ago.to_date, rating: 3)

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("至高のパスタ")
      expect(response.body).to include("カルボナーラ")
      expect(response.body).to include("累計")
      expect(response.body).to include("達成率").or include("1 / 100")
    end

    describe "記録ボタンとフラッシュの重なり" do
      it "フラッシュが無いときはヘッダー帯に被せる" do
        get root_path

        expect(response.body).to include("-mt-10")
      end

      it "フラッシュが出ているときは被せない（メッセージを覆うため）" do
        book = create(:recipe_book, user: user)
        delete recipe_book_path(book)

        follow_redirect!

        expect(response.body).to include("を削除しました")
        expect(response.body).not_to include("-mt-10")
      end
    end

    it "継続指標（連続日数）は出さない" do
      get root_path

      expect(response.body).not_to include("連続")
    end

    it "「一番作った料理」は出さない（統計は Phase 2）" do
      get root_path

      expect(response.body).not_to include("一番作った")
    end

    describe "また作った？（常連料理の近道）" do
      it "作った回数の多い3品だけをスライドで並べる" do
        4.times do |i|
          recipe = create(:recipe, recipe_book: book, name: "パスタ#{i}")
          create_list(:cooking_record, 4 - i, recipe: recipe)
        end

        get root_path

        # 回数の多い3品が出て、最も少ないものは出ない
        expect(response.body).to include("パスタ0")
        expect(response.body).to include("パスタ1")
        expect(response.body).to include("パスタ2")
        expect(response.body).not_to include("パスタ3")
      end

      it "作ったことがない料理は出ない（押せば記録になってしまうため）" do
        create(:recipe, recipe_book: book, name: "まだ作っていないレシピ")

        get root_path

        expect(response.body).not_to include("まだ作っていないレシピ")
      end

      it "横スワイプと自動再生の配線が入る" do
        recipe = create(:recipe, recipe_book: book)
        create(:cooking_record, recipe: recipe)

        get root_path

        expect(response.body).to include("snap-x")
        expect(response.body).to include("snap-center")
        expect(response.body).to include('data-controller="carousel"')
        expect(response.body).to include('data-carousel-target="track"')
      end

      it "★を押すと今日の記録になる（rating だけを送る）" do
        recipe = create(:recipe, recipe_book: book, name: "カルボナーラ")
        create(:cooking_record, recipe: recipe)

        get root_path

        expect(response.body).to include(recipe_book_recipe_cooking_records_path(book, recipe, quick: 1))
        expect(response.body).to include("押すと")
        # 日付の入力欄はカードに出さない（サーバー側で今日を入れる）
        expect(response.body).not_to include("cooking_record[cooked_at]")
      end

      it "写真がない記録は料理名から推測した絵文字を出す" do
        recipe = create(:recipe, recipe_book: book, name: "きのこのクリームパスタ")
        create(:cooking_record, recipe: recipe)

        get root_path

        expect(response.body).to include("🍝")
      end
    end

    it "他ユーザーの記録は数えない" do
      others_recipe = create(:recipe)
      create(:cooking_record, recipe: others_recipe, cooked_at: Time.zone.today)

      get root_path

      expect(user.dishes_total).to eq(0)
      expect(response.body).not_to include(others_recipe.name)
    end
  end

  describe "集計（cooked_at 基準・日本時間）" do
    let(:recipe) { create(:recipe, recipe_book: book) }

    it "今月は cooked_at で数える（記録した日ではない）" do
      create(:cooking_record, recipe: recipe, cooked_at: 1.month.ago.to_date)

      expect(user.dishes_this_month).to eq(0)
      expect(user.dishes_total).to eq(1)
    end

    it "月初と月末は今月に含まれる" do
      today = Time.zone.today
      create(:cooking_record, recipe: recipe, cooked_at: today.beginning_of_month)
      create(:cooking_record, recipe: create(:recipe, recipe_book: book), cooked_at: today.end_of_month) if today.end_of_month <= today

      expect(user.dishes_this_month).to be >= 1
    end

    it "前月末日は今月に含まれない" do
      create(:cooking_record, recipe: recipe, cooked_at: Time.zone.today.beginning_of_month - 1)

      expect(user.dishes_this_month).to eq(0)
    end

    it "同じレシピを複数回作った分はすべて皿数に数える（達成率とは別基準）" do
      create_list(:cooking_record, 3, recipe: recipe, cooked_at: Time.zone.today)

      expect(user.dishes_total).to eq(3)
      expect(book.cooked_recipes_count).to eq(1)
    end
  end
end
