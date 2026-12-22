# Append-only: an attempt is never amended. The record of what somebody could
# recall, and when, survives the schedule moving on — the schedule is the
# current state, this is the history that state was derived from, and a history
# you can edit is not evidence of anything.
#
# Deleting is a different question from editing. Erasing an organisation has to
# remove its attempts with it: under the NDPR this product teaches, a person can
# ask for their data to be erased, and a row that cannot be deleted would be a
# defect rather than a safeguard. So this blocks updates and permits destroys,
# which is also what lets the demo seeds be re-run.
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

  # Not `readonly?`, which Rails also checks on destroy and which therefore made
  # the whole record undeletable — including by the seeds, which could only ever
  # run once against an empty database.
  before_update do
    raise ActiveRecord::ReadOnlyRecord,
          "A review attempt records what happened and is never amended"
  end

  private

  def derive_correct_from_grade
    return if grade.nil?

    self.correct = grade >= PASSING_GRADE
  end
end
