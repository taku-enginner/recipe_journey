FactoryBot.define do
  factory :recipe_book do
    user
    title { "至高のパスタ" }
    author { "リュウジ" }
    total_recipes_count { 100 }

    trait :without_total do
      total_recipes_count { nil }
    end
  end
end
