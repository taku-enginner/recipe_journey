require "rails_helper"

# つくりたい（🔖）。★の二重用法をやめ、手で付ける印をこちらに移した。
# 旅の残りに付ける印なので「まだ」の中でだけ意味を持つ。
RSpec.describe "Bookmarks", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user) }
  let!(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

  describe "未認証" do
    it "付けられない" do
      post recipe_book_recipe_bookmark_path(book, recipe)

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    it "付けられる / 外せる" do
      post recipe_book_recipe_bookmark_path(book, recipe)
      expect(recipe.reload.bookmarked?).to be true

      delete recipe_book_recipe_bookmark_path(book, recipe)
      expect(recipe.reload.bookmarked?).to be false
    end

    it "他ユーザーのレシピには付けられない" do
      others_book = create(:recipe_book)
      others_recipe = create(:recipe, recipe_book: others_book)

      post recipe_book_recipe_bookmark_path(others_book, others_recipe)

      expect(response).to have_http_status(:not_found)
      expect(others_recipe.reload.bookmarked?).to be false
    end

    it "作った時点で自動的に外れる（通過した地点に印は残さない）" do
      recipe.update!(bookmarked: true)

      create(:cooking_record, recipe: recipe)

      expect(recipe.reload.bookmarked?).to be false
    end

    describe "本の詳細" do
      it "「まだ」の中で 🔖 が先頭に来る" do
        marked = create(:recipe, recipe_book: book, name: "しるしのあるほう", bookmarked: true)

        get recipe_book_path(book)

        expect(response.body.index(marked.name)).to be < response.body.index(recipe.name)
      end

      it "「まだ」を「作った」より先に出す" do
        cooked = create(:recipe, recipe_book: book, name: "作ったほう")
        create(:cooking_record, recipe: cooked)

        get recipe_book_path(book)

        expect(response.body.index(recipe.name)).to be < response.body.index(cooked.name)
      end

      # 記録が0件のレシピ詳細は料理名と本のタイトルしか無い。
      # 通る意味がほとんど無いのに、記録するには必ず経由していた
      it "「まだ」の行は記録シートへ直行する（レシピ詳細を経由しない）" do
        get recipe_book_path(book)

        expect(response.body).to include(new_recipe_book_recipe_cooking_record_path(book, recipe))
      end

      it "🔖 のトグルは「まだ」の行にだけ置く" do
        cooked = create(:recipe, recipe_book: book, name: "作ったほう")
        create(:cooking_record, recipe: cooked)

        get recipe_book_path(book)

        expect(response.body).to include(recipe_book_recipe_bookmark_path(book, recipe))
        expect(response.body).not_to include(recipe_book_recipe_bookmark_path(book, cooked))
      end
    end
  end
end
