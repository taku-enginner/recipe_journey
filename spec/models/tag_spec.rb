require "rails_helper"

RSpec.describe Tag, type: :model do
  describe "バリデーション" do
    it "名前があれば有効" do
      expect(build(:tag)).to be_valid
    end

    it "名前がないと無効" do
      expect(build(:tag, name: nil)).not_to be_valid
    end

    it "前後の空白は落とす" do
      tag = create(:tag, name: "  トマト  ")

      expect(tag.name).to eq("トマト")
    end

    it "同じユーザーの同名タグは作れない" do
      user = create(:user)
      create(:tag, user: user, name: "トマト")

      expect(build(:tag, user: user, name: "トマト")).not_to be_valid
    end

    it "別のユーザーなら同名でも作れる" do
      create(:tag, user: create(:user), name: "トマト")

      expect(build(:tag, user: create(:user), name: "トマト")).to be_valid
    end
  end

  describe ".find_or_create_for" do
    let(:user) { create(:user) }

    it "同名タグがあれば使い回す" do
      existing = create(:tag, user: user, name: "トマト")

      expect { described_class.find_or_create_for(user, "トマト") }
        .not_to change(Tag, :count)
      expect(described_class.find_or_create_for(user, "トマト")).to eq(existing)
    end

    it "空白のみなら作らない" do
      expect { described_class.find_or_create_for(user, "  ") }
        .not_to change(Tag, :count)
      expect(described_class.find_or_create_for(user, "  ")).to be_nil
    end
  end

  describe "本を跨いだ集計（ユーザー単位にした理由）" do
    it "別の本のレシピにも同じタグを付けられる" do
      user = create(:user)
      tag = create(:tag, user: user, name: "トマト")
      recipe_a = create(:recipe, recipe_book: create(:recipe_book, user: user))
      recipe_b = create(:recipe, recipe_book: create(:recipe_book, user: user))

      recipe_a.tags << tag
      recipe_b.tags << tag

      expect(tag.recipes).to contain_exactly(recipe_a, recipe_b)
    end
  end

  describe "削除" do
    it "ユーザーを消すとタグも消える" do
      tag = create(:tag)

      expect { tag.user.destroy! }.to change(Tag, :count).by(-1)
    end

    it "レシピを消しても紐付けだけ消えてタグは残る" do
      user = create(:user)
      tag = create(:tag, user: user)
      recipe = create(:recipe, recipe_book: create(:recipe_book, user: user))
      recipe.tags << tag

      expect { recipe.destroy! }.to change(RecipeTag, :count).by(-1)
      expect(Tag.exists?(tag.id)).to be true
    end
  end
end
