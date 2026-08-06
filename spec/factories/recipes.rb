FactoryBot.define do
  factory :recipe do
    recipe_book
    sequence(:name) { |n| "パスタ#{n}" }
  end
end
