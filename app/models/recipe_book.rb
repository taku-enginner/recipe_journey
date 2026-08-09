class RecipeBook < ApplicationRecord
  belongs_to :user
  has_many :recipes, dependent: :destroy
  has_many :cooking_records, through: :recipes

  has_one_attached :cover_image do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 200, 260 ], format: :webp, saver: { quality: 75 }
    attachable.variant :display, resize_to_limit: [ 600, 800 ], format: :webp, saver: { quality: 80 }
  end

  validates :title, presence: true
  validates :total_recipes_count,
            numericality: { only_integer: true, greater_than: 0 },
            allow_nil: true

  scope :recently_added, -> { order(created_at: :desc) }

  # ホームの「今の旅」。全冊を並べると冊数に比例して縦に伸びるので、
  # 最近記録した本だけを最後に記録した順で引く
  scope :recently_recorded, ->(since) {
    joins(:cooking_records)
      .where(cooking_records: { cooked_at: since.. })
      .group(:id)
      .order(Arel.sql("MAX(cooking_records.cooked_at) DESC"))
  }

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

  # 1皿でも記録があれば旅は始まっている。積読と区別するために使う
  def started?
    cooking_records.any?
  end

  # 同じレシピを何度作ってもここでは1皿ずつ数える
  def dishes_count
    cooking_records.count
  end

  def average_rating
    cooking_records.average(:rating)&.round(1)
  end

  # 最初に作った日から最後に作った日まで。1件も無ければ nil
  def journey_range
    first = cooking_records.minimum(:cooked_at)
    return nil if first.nil?

    first..cooking_records.maximum(:cooked_at)
  end

  # 旅の長さ。同じ月に始めて終わったら1ヶ月と数える
  def journey_months
    range = journey_range
    return nil if range.nil?

    months = (range.end.year - range.begin.year) * 12 + (range.end.month - range.begin.month)
    months + 1
  end
end
