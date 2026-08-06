class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :recipe_books, dependent: :destroy
  has_many :recipes, through: :recipe_books
  has_many :cooking_records, through: :recipes
  has_many :tags, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :favorite_recipes, through: :favorites, source: :recipe

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  def dishes_this_month
    cooking_records.cooked_in(Time.zone.today.all_month).count
  end

  def dishes_total
    cooking_records.count
  end
end
