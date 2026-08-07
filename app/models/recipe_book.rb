class RecipeBook < ApplicationRecord
  belongs_to :user
  has_many :recipes, dependent: :destroy

  has_one_attached :cover_image do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 200, 260 ], format: :webp, saver: { quality: 75 }
    attachable.variant :display, resize_to_limit: [ 600, 800 ], format: :webp, saver: { quality: 80 }
  end

  validates :title, presence: true
  validates :total_recipes_count,
            numericality: { only_integer: true, greater_than: 0 },
            allow_nil: true

  scope :recently_added, -> { order(created_at: :desc) }

  def progress_available?
    total_recipes_count.present?
  end

  def cooked_recipes_count
    recipes.cooked.count
  end

  def achievement_rate
    return nil unless progress_available?

    (cooked_recipes_count * 100.0 / total_recipes_count).floor
  end

  def completed?
    progress_available? && cooked_recipes_count >= total_recipes_count
  end

  # 残り何品か。分母が無い本では出せない
  def remaining_count
    return nil unless progress_available?

    [ total_recipes_count - cooked_recipes_count, 0 ].max
  end
end
