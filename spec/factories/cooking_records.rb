FactoryBot.define do
  factory :cooking_record do
    recipe
    cooked_at { Date.current }
    rating { 3 }

    trait :with_notes do
      comment { "少し塩味が強かった" }
    end
  end
end
