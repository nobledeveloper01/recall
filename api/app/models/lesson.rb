class Lesson < ApplicationRecord
  belongs_to :unit
  has_one :course, through: :unit
  has_many :retrieval_items, -> { order(:position) }, dependent: :destroy,
                                                      inverse_of: :lesson

  validates :title, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
