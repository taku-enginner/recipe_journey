class CookingRecord < ApplicationRecord
  RATINGS = (1..5).freeze

  belongs_to :recipe

  # 原寸のまま配信すると数MBの写真が一覧にも流れるので、用途別に縮小しておく
  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 200, 200 ], format: :webp, saver: { quality: 75 }
    attachable.variant :display, resize_to_limit: [ 1000, 1000 ], format: :webp, saver: { quality: 80 }
  end

  # 未登録の料理をその場で登録しながら記録するときにフォームから受け取る
  attr_accessor :recipe_name, :recipe_book_id

  validates :cooked_at, presence: true
  validates :rating, presence: true, inclusion: { in: RATINGS }
  validate :cooked_at_not_in_future

  scope :recent_first, -> { order(cooked_at: :desc, created_at: :desc) }
  scope :cooked_in, ->(range) { where(cooked_at: range) }

  # つくりたい（🔖）は旅の残りに付ける印なので、通過した地点には残さない
  after_create_commit :clear_recipe_bookmark

  def self.default_cooked_at
    Date.current
  end

  private
    def clear_recipe_bookmark
      recipe.update_column(:bookmarked, false) if recipe.bookmarked?
    end

    def cooked_at_not_in_future
      return if cooked_at.blank?

      errors.add(:cooked_at, :in_future) if cooked_at > Date.current
    end
end
