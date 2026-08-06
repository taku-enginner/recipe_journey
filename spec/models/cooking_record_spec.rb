require "rails_helper"

RSpec.describe CookingRecord, type: :model do
  describe "バリデーション" do
    it "作った日と評価があれば有効（感想・写真は任意）" do
      record = build(:cooking_record)

      expect(record).to be_valid
      expect(record.comment).to be_nil
    end

    it "作った日がないと無効" do
      expect(build(:cooking_record, cooked_at: nil)).not_to be_valid
    end

    it "評価がないと無効" do
      expect(build(:cooking_record, rating: nil)).not_to be_valid
    end

    it "評価が範囲外だと無効" do
      expect(build(:cooking_record, rating: 0)).not_to be_valid
      expect(build(:cooking_record, rating: 6)).not_to be_valid
    end

    it "過去の日付で記録できる（稼働時間外に作った分を翌日入れられる）" do
      expect(build(:cooking_record, cooked_at: 3.days.ago.to_date)).to be_valid
    end

    it "未来の日付は入れられない" do
      record = build(:cooking_record, cooked_at: Date.current + 1)

      expect(record).not_to be_valid
      expect(record.errors.full_messages.join).to include("未来の日付")
    end
  end

  describe ".default_cooked_at" do
    it "今日（日本時間）を返す" do
      expect(described_class.default_cooked_at).to eq(Time.zone.today)
    end
  end

  describe "レシピとの関係" do
    it "レシピを消すと記録も消える" do
      record = create(:cooking_record)

      expect { record.recipe.destroy! }.to change(CookingRecord, :count).by(-1)
    end

    it "本を消すと記録も消える" do
      record = create(:cooking_record)

      expect { record.recipe.recipe_book.destroy! }.to change(CookingRecord, :count).by(-1)
    end
  end
end
