require "rails_helper"

RSpec.describe RecipeTag, type: :model do
  it "同じレシピに同じタグを二重に付けられない" do
    recipe_tag = create(:recipe_tag)

    duplicate = build(:recipe_tag, recipe: recipe_tag.recipe, tag: recipe_tag.tag)

    expect(duplicate).not_to be_valid
  end
end
