class Favorite < ApplicationRecord
  belongs_to :user
  belongs_to :recipe

  validates :recipe_id, uniqueness: { scope: :user_id }

  # user_id は recipe -> recipe_book -> user で辿れる情報の二重管理になるので、
  # 食い違ったレコードが作られないようにここで塞ぐ
  validate :recipe_must_belong_to_user

  private
    def recipe_must_belong_to_user
      return if user_id.blank? || recipe.nil?

      errors.add(:recipe, :invalid) unless recipe.recipe_book.user_id == user_id
    end
end
