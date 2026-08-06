require "rails_helper"

RSpec.describe "日本語化", type: :model do
  it "default_locale が ja" do
    expect(I18n.default_locale).to eq(:ja)
  end

  it "タイムゾーンが日本時間（今月の集計と cooked_at の日付境界に影響する）" do
    expect(Time.zone.name).to eq("Asia/Tokyo")
  end

  it "未入力のエラーが日本語になる" do
    book = RecipeBook.new(title: nil)
    book.valid?

    expect(book.errors.full_messages).to include("タイトルを入力してください")
  end

  it "数値のエラーが日本語になる" do
    book = build(:recipe_book, total_recipes_count: 0)
    book.valid?

    expect(book.errors.full_messages.first).to include("全レシピ数")
    expect(book.errors.full_messages.first).to include("より大きい数にしてください")
  end

  it "翻訳の欠落がない" do
    book = RecipeBook.new
    book.valid?

    expect(book.errors.full_messages.join).not_to include("translation missing")
  end
end
