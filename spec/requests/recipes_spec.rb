require "rails_helper"

RSpec.describe "Recipes", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user) }

  describe "未認証" do
    it "追加できない" do
      post recipe_book_recipes_path(book), params: { recipe: { name: "カルボナーラ" } }

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "認証済み" do
    before { sign_in(user) }

    describe "POST" do
      it "レシピ名だけで追加でき、作成記録なしで存在できる" do
        expect {
          post recipe_book_recipes_path(book), params: { recipe: { name: "ペペロンチーノ" } }
        }.to change(Recipe, :count).by(1)

        recipe = Recipe.last
        expect(recipe.name).to eq("ペペロンチーノ")
        expect(recipe.recipe_book).to eq(book)
        expect(response).to redirect_to(book)
      end

      it "レシピ名が空なら追加されない" do
        expect {
          post recipe_book_recipes_path(book), params: { recipe: { name: "" } }
        }.not_to change(Recipe, :count)

        expect(response).to redirect_to(book)
      end
    end

    describe "画面" do
      let!(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

      it "本の詳細にレシピが並ぶ" do
        get recipe_book_path(book)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("カルボナーラ")
      end

      it "レシピ詳細が開ける" do
        get recipe_book_recipe_path(book, recipe)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("カルボナーラ")
      end

      describe "「‹」の行き先" do
        # 本の詳細に固定していると、ホームのカルーセルから入った人が
        # 見たことのない画面に「戻る」ことになる
        it "既定は本の詳細" do
          get recipe_book_recipe_path(book, recipe)

          expect(response.body).to include("本の詳細")
          expect(response.body).to include(recipe_book_path(book))
        end

        it "ホームから来たならホームに戻す" do
          get recipe_book_recipe_path(book, recipe, from: "home")

          expect(response.body).to include(">ホーム</span>")
        end

        it "知らない値は既定に倒す" do
          get recipe_book_recipe_path(book, recipe, from: "どこか")

          expect(response.body).to include("本の詳細")
        end
      end

      it "編集フォームが開ける" do
        get edit_recipe_book_recipe_path(book, recipe)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("レシピを編集")
      end
    end

    describe "更新と削除" do
      let!(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

      it "名前を直せる（誤入力の修正は実用上必須）" do
        patch recipe_book_recipe_path(book, recipe), params: { recipe: { name: "カルボナーラ（改）" } }

        expect(recipe.reload.name).to eq("カルボナーラ（改）")
      end

      it "削除できる" do
        expect { delete recipe_book_recipe_path(book, recipe) }.to change(Recipe, :count).by(-1)
      end
    end

    describe "タグ" do
      let!(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

      it "編集画面で新しいタグを打つと作られて紐付く" do
        expect {
          patch recipe_book_recipe_path(book, recipe),
                params: { recipe: { name: recipe.name, new_tag_names: "クリーム, 卵" } }
        }.to change(Tag, :count).by(2)

        expect(recipe.reload.tags.map(&:name)).to contain_exactly("クリーム", "卵")
      end

      it "読点区切りでも複数付けられる" do
        patch recipe_book_recipe_path(book, recipe),
              params: { recipe: { name: recipe.name, new_tag_names: "トマト、魚介" } }

        expect(recipe.reload.tags.map(&:name)).to contain_exactly("トマト", "魚介")
      end

      it "同じ名前を打っても既存タグを使い回す" do
        existing = create(:tag, user: user, name: "クリーム")

        expect {
          patch recipe_book_recipe_path(book, recipe),
                params: { recipe: { name: recipe.name, new_tag_names: "クリーム" } }
        }.not_to change(Tag, :count)

        expect(recipe.reload.tags).to contain_exactly(existing)
      end

      it "既存タグをチェックで付け外しできる" do
        tag = create(:tag, user: user, name: "トマト")

        patch recipe_book_recipe_path(book, recipe),
              params: { recipe: { name: recipe.name, tag_ids: [ tag.id ] } }
        expect(recipe.reload.tags).to contain_exactly(tag)

        patch recipe_book_recipe_path(book, recipe),
              params: { recipe: { name: recipe.name, tag_ids: [] } }
        expect(recipe.reload.tags).to be_empty
      end

      it "レシピ詳細にタグが出る" do
        recipe.tags << create(:tag, user: user, name: "クリーム")

        get recipe_book_recipe_path(book, recipe)

        expect(response.body).to include("クリーム")
      end

      it "編集画面に自分のタグだけが候補として出る" do
        create(:tag, user: user, name: "自分のタグ")
        create(:tag, name: "他人のタグ")

        get edit_recipe_book_recipe_path(book, recipe)

        expect(response.body).to include("自分のタグ")
        expect(response.body).not_to include("他人のタグ")
      end
    end

    describe "他ユーザーの本のレシピ" do
      let(:others_book) { create(:recipe_book) }
      let(:others_recipe) { create(:recipe, recipe_book: others_book, name: "他人のレシピ") }

      it "追加できない" do
        expect {
          post recipe_book_recipes_path(others_book), params: { recipe: { name: "侵入" } }
        }.not_to change(Recipe, :count)

        expect(response).to have_http_status(:not_found)
      end

      it "表示できない" do
        get recipe_book_recipe_path(others_book, others_recipe)

        expect(response).to have_http_status(:not_found)
      end

      it "削除できない" do
        others_recipe

        expect { delete recipe_book_recipe_path(others_book, others_recipe) }
          .not_to change(Recipe, :count)

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
