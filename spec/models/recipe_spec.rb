require "rails_helper"

RSpec.describe Recipe, type: :model do
  describe "バリデーション" do
    it "レシピ名があれば有効" do
      expect(build(:recipe)).to be_valid
    end

    it "レシピ名がないと無効" do
      expect(build(:recipe, name: nil)).not_to be_valid
    end
  end

  describe "レシピ本との関係" do
    it "本を消すとレシピも消える" do
      recipe = create(:recipe)

      expect { recipe.recipe_book.destroy! }.to change(Recipe, :count).by(-1)
    end
  end
end
