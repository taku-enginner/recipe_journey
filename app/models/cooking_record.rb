class CookingRecord < ApplicationRecord
  RATINGS = (1..5).freeze

  belongs_to :recipe

  has_one_attached :image

  # 未登録の料理をその場で登録しながら記録するときにフォームから受け取る
  attr_accessor :recipe_name, :recipe_book_id

  validates :cooked_at, presence: true
  validates :rating, presence: true, inclusion: { in: RATINGS }
  validate :cooked_at_not_in_future

  scope :recent_first, -> { order(cooked_at: :desc, created_at: :desc) }
  scope :cooked_in, ->(range) { where(cooked_at: range) }

  def self.default_cooked_at
    Date.current
  end

  private
    def cooked_at_not_in_future
      return if cooked_at.blank?

      errors.add(:cooked_at, :in_future) if cooked_at > Date.current
    end
end
