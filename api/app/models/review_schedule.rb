# One row per person per retrieval item: when they next have to recall it, and
# how well it has been going. Created on first exposure, then advanced by the
# scheduler after every answer.
class ReviewSchedule < ApplicationRecord
  include OrganisationScoped

  belongs_to :user
  belongs_to :retrieval_item

  validates :next_due_on, presence: true
  validates :interval_days, :repetitions, :lapses,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :ease, numericality: { greater_than_or_equal_to: 1.3 }

  # Due today counts as due, not late: somebody has the whole day to answer.
  scope :due_on,     ->(date = Date.current) { where(next_due_on: ..date) }
  scope :overdue_on, ->(date = Date.current) { where(next_due_on: ...date) }
  scope :for_course, lambda { |course|
    joins(retrieval_item: { lesson: :unit })
      .where(units: { course_id: course.id })
  }

  def due?(on = Date.current)     = next_due_on <= on
  def overdue?(on = Date.current) = next_due_on < on

  # "Holding" is the per-item version of retained: the last answer was right
  # and the next check has not been missed. It flips to false on its own when
  # a due date passes, which is the whole point of the product.
  def holding?(on = Date.current) = last_correct? && !overdue?(on)
end
