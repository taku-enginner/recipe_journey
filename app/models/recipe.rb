class Recipe < ApplicationRecord
  belongs_to :recipe_book
  has_many :cooking_records, dependent: :destroy
  has_many :recipe_tags, dependent: :destroy
  has_many :tags, through: :recipe_tags
  has_many :favorites, dependent: :destroy

  attr_accessor :new_tag_names

  after_save :attach_new_tags

  validates :name, presence: true

  scope :by_name, -> { order(:name) }
  scope :cooked, -> { where(id: CookingRecord.select(:recipe_id)) }
  scope :not_cooked, -> { where.not(id: CookingRecord.select(:recipe_id)) }

  # 記録の起点の「よく作る」。手で育てる印ではなく、作った回数から自動で決まる
  scope :most_cooked, -> {
    joins(:cooking_records)
      .group(:id)
      .order(Arel.sql("COUNT(cooking_records.id) DESC"), Arel.sql("MAX(cooking_records.cooked_at) DESC"))
  }

  # 「作った」は最後に作った順。直前に作ったものが上に来る
  scope :recently_cooked, -> {
    joins(:cooking_records)
      .group(:id)
      .order(Arel.sql("MAX(cooking_records.cooked_at) DESC"))
  }

  # 「まだ」は 🔖 を先頭に、あとは登録順。旅の残りなので減っていくのが進捗
  scope :bookmarked_first, -> { order(bookmarked: :desc, created_at: :asc) }

  def cooked?
    cooking_records.any?
  end

  def cooked_count
    cooking_records.size
  end

  def average_rating
    cooking_records.average(:rating)&.round(1)
  end

  def favorited_by?(user)
    favorites.any? { |favorite| favorite.user_id == user.id }
  end

  private
    def attach_new_tags
      return if new_tag_names.blank?

      user = recipe_book.user

      new_tag_names.split(/[,、]/).each do |raw_name|
        tag = Tag.find_or_create_for(user, raw_name)
        next if tag.nil? || tags.include?(tag)

        tags << tag
      end

      self.new_tag_names = nil
    end
end
