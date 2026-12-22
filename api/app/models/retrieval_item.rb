# One question. The whole schedule acts on these, not on lessons: a person can
# remember three things from a lesson and have forgotten the fourth, and a
# schedule that works at lesson granularity cannot represent that.
class RetrievalItem < ApplicationRecord
  KINDS = %w[free_text multiple_choice].freeze

  belongs_to :lesson
  has_one :unit, through: :lesson
  has_many :review_schedules, dependent: :destroy
  has_many :review_attempts, dependent: :destroy

  validates :prompt, :answer, presence: true
  validates :kind, inclusion: { in: KINDS }
  validate :multiple_choice_needs_choices

  def course = lesson.unit.course

  private

  def multiple_choice_needs_choices
    return unless kind == "multiple_choice"
    return if choices.is_a?(Array) && choices.size >= 2

    errors.add(:choices, "must offer at least two options")
  end
end
