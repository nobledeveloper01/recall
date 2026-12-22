# Append-only. Never updated and never deleted, so the record of what somebody
# could recall, and when, survives the schedule moving on. The schedule is the
# current state; this is the history that state was derived from.
class ReviewAttempt < ApplicationRecord
  include OrganisationScoped

  belongs_to :user
  belongs_to :retrieval_item

  # SM-2 takes a 0-5 self-assessed grade. 3 and above is a pass.
  PASSING_GRADE = 3
  GRADES = (0..5).freeze

  validates :grade, inclusion: { in: GRADES }
  validates :answered_at, presence: true
  validates :interval_days_before,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  before_validation :derive_correct_from_grade

  scope :since, ->(time) { where(answered_at: time..) }

  def readonly? = persisted?

  private

  def derive_correct_from_grade
    return if grade.nil?

    self.correct = grade >= PASSING_GRADE
  end
end
