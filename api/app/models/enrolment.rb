class Enrolment < ApplicationRecord
  include OrganisationScoped

  belongs_to :user
  belongs_to :course
  belongs_to :cohort, optional: true

  validates :started_at, presence: true
  validates :user_id, uniqueness: { scope: :course_id,
                                    message: "is already enrolled on this course" }
  validate :cohort_must_be_for_this_course

  scope :completed, -> { where.not(completed_at: nil) }

  def completed? = completed_at.present?

  # Retained is never stored. It depends on which checks are due today and how
  # the last ones went, so a stored copy would be wrong by tomorrow morning —
  # the same reason Baseline refuses to store an evidence verdict.
  #
  # Strict on purpose: every check that has come due has been answered, and the
  # most recent answer to each item was right. That sounds harsh until you
  # notice it is self-healing — a wrong answer reschedules the item for
  # tomorrow, so one bad day costs one day, not the course.
  def retained?(on = Date.current)
    return false unless completed?

    states = schedule_states
    return false if states.empty?

    states.all? { |s| s.holding?(on) }
  end

  # The honest partial figure, for when the binary is too blunt to be useful.
  def holding_ratio(on = Date.current)
    states = schedule_states
    return nil if states.empty?

    states.count { |s| s.holding?(on) }.fdiv(states.size)
  end

  def schedule_states
    @schedule_states ||= ReviewSchedule.where(user_id: user_id).for_course(course).to_a
  end

  private

  def cohort_must_be_for_this_course
    return if cohort.nil?
    return if cohort.course_id == course_id

    errors.add(:cohort, "belongs to a different course")
  end
end
