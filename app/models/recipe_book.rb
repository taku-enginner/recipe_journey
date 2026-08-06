class RecipeBook < ApplicationRecord
  belongs_to :user
  has_many :recipes, dependent: :destroy

  has_one_attached :cover_image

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
end
