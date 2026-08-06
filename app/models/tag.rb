class Tag < ApplicationRecord
  belongs_to :user
  has_many :recipe_tags, dependent: :destroy
  has_many :recipes, through: :recipe_tags

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { scope: :user_id }

  scope :by_name, -> { order(:name) }

  def self.find_or_create_for(user, name)
    normalized = name.to_s.strip
    return nil if normalized.blank?

    user.tags.find_or_create_by!(name: normalized)
  end
end
