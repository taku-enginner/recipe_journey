require "rails_helper"

RSpec.describe RecipeBook, type: :model do
  describe "バリデーション" do
    it "タイトルがあれば有効" do
      expect(build(:recipe_book)).to be_valid
    end

    it "タイトルがないと無効" do
      expect(build(:recipe_book, title: nil)).not_to be_valid
    end

    it "全レシピ数は未入力でも有効" do
      expect(build(:recipe_book, :without_total)).to be_valid
    end

    it "全レシピ数が 0 以下だと無効" do
      expect(build(:recipe_book, total_recipes_count: 0)).not_to be_valid
    end
  end

  describe "#progress_available?" do
    it "全レシピ数が入っていれば true" do
      expect(build(:recipe_book, total_recipes_count: 100).progress_available?).to be true
    end

    it "未入力なら false（達成率を出さない）" do
      expect(build(:recipe_book, :without_total).progress_available?).to be false
    end
  end

  describe "達成率" do
    let(:book) { create(:recipe_book, total_recipes_count: 100) }

    it "作成記録のあるレシピ数を数える" do
      cooked = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: cooked)
      create(:recipe, recipe_book: book) # 未作成

      expect(book.cooked_recipes_count).to eq(1)
    end

    it "同じレシピを何回作っても 1 品として数える" do
      recipe = create(:recipe, recipe_book: book)
      create_list(:cooking_record, 3, recipe: recipe)

      expect(book.cooked_recipes_count).to eq(1)
      expect(recipe.cooked_count).to eq(3)
    end

    it "達成率は作成済み数 / 全レシピ数" do
      37.times do
        recipe = create(:recipe, recipe_book: book)
        create(:cooking_record, recipe: recipe)
      end

      expect(book.achievement_rate).to eq(37)
    end

    it "端数は切り捨てる（未達を切り上げて見せない）" do
      book = create(:recipe_book, total_recipes_count: 3)
      recipe = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: recipe)

      expect(book.achievement_rate).to eq(33)
    end

    it "全レシピ数が未入力なら達成率は nil（分母に登録済みレシピ数を使わない）" do
      book = create(:recipe_book, :without_total)
      recipe = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: recipe)

      expect(book.achievement_rate).to be_nil
      expect(book.cooked_recipes_count).to eq(1)
    end
  end

  describe "#completed?" do
    it "作成済みが全レシピ数に達したら true" do
      book = create(:recipe_book, total_recipes_count: 2)
      2.times do
        recipe = create(:recipe, recipe_book: book)
        create(:cooking_record, recipe: recipe)
      end

      expect(book).to be_completed
    end

    it "1品でも残っていれば false" do
      book = create(:recipe_book, total_recipes_count: 2)
      recipe = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: recipe)

      expect(book).not_to be_completed
    end

    it "全レシピ数が未入力の本では発火しない" do
      book = create(:recipe_book, :without_total)
      recipe = create(:recipe, recipe_book: book)
      create(:cooking_record, recipe: recipe)

      expect(book).not_to be_completed
    end
  end

  describe "ユーザーの削除" do
    it "ユーザーを消すとレシピ本も消える" do
      book = create(:recipe_book)

      expect { book.user.destroy! }.to change(RecipeBook, :count).by(-1)
    end
  end
end
