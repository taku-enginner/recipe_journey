require "rails_helper"

RSpec.describe Favorite, type: :model do
  let(:user) { create(:user) }
  let(:recipe) { create(:recipe, recipe_book: create(:recipe_book, user: user)) }

  it "自分のレシピならお気に入りにできる" do
    expect(build(:favorite, user: user, recipe: recipe)).to be_valid
  end

  it "同じレシピを二重にお気に入りできない" do
    create(:favorite, user: user, recipe: recipe)

    expect(build(:favorite, user: user, recipe: recipe)).not_to be_valid
  end

  # user_id は recipe -> recipe_book -> user の二重管理になるので、
  # 食い違ったレコードが作れないことを担保する
  it "他ユーザーのレシピはお気に入りにできない" do
    others_recipe = create(:recipe, recipe_book: create(:recipe_book))

    expect(build(:favorite, user: user, recipe: others_recipe)).not_to be_valid
  end

  describe "削除の連鎖" do
    it "レシピを消すとお気に入りも消える" do
      favorite = create(:favorite, user: user, recipe: recipe)

      expect { favorite.recipe.destroy! }.to change(Favorite, :count).by(-1)
    end

    it "ユーザーを消すとお気に入りも消える" do
      create(:favorite, user: user, recipe: recipe)

      expect { user.destroy! }.to change(Favorite, :count).by(-1)
    end
  end

  describe "Recipe#favorited_by?" do
    it "お気に入りにしていれば true" do
      create(:favorite, user: user, recipe: recipe)

      expect(recipe.reload.favorited_by?(user)).to be true
    end

    it "していなければ false" do
      expect(recipe.favorited_by?(user)).to be false
    end
  end
end
