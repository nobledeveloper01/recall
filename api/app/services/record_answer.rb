# Records one answer: appends the attempt, then advances the schedule.
#
# Both happen or neither does. A written attempt with an unmoved schedule would
# show the learner the same card again forever; a moved schedule with no attempt
# would lose the evidence the schedule was derived from.
class RecordAnswer
  Result = Data.define(:attempt, :schedule, :outcome)

  def initialize(user:, retrieval_item:, grade:, on: Date.current, now: Time.current)
    @user = user
    @item = retrieval_item
    @grade = grade
    @on = on
    @now = now
  end

  def call
    schedule = ReviewSchedule.find_or_initialize_by(user: @user, retrieval_item: @item)
    outcome = Scheduler.default.advance(
      grade: @grade,
      interval_days: schedule.interval_days,
      ease: schedule.ease,
      repetitions: schedule.repetitions,
      lapses: schedule.lapses,
      on: @on
    )

    ActiveRecord::Base.transaction do
      attempt = ReviewAttempt.create!(
        user: @user, retrieval_item: @item, grade: @grade,
        interval_days_before: schedule.interval_days, answered_at: @now
      )

      schedule.assign_attributes(
        next_due_on: outcome.next_due_on, interval_days: outcome.interval_days,
        ease: outcome.ease, repetitions: outcome.repetitions,
        lapses: outcome.lapses, last_correct: outcome.correct?,
        last_reviewed_at: @now
      )
      schedule.save!

      mark_course_complete_if_finished

      Result.new(attempt: attempt, schedule: schedule, outcome: outcome)
    end
  end

  private

  # "Completed" means first exposure to every question on the course: the
  # learner has been through the material. It is set here rather than by the
  # learner pressing a button, because a self-declared completion is a claim
  # and this is meant to be a record of what happened.
  #
  # Note what it is not. Completing a course says nothing about whether any of
  # it stuck, which is exactly why the two numbers are kept apart.
  def mark_course_complete_if_finished
    course = @item.lesson.unit.course
    enrolment = Enrolment.find_by(user: @user, course: course)
    return if enrolment.nil? || enrolment.completed?

    total = RetrievalItem.joins(lesson: :unit).where(units: { course_id: course.id }).count
    return if total.zero?

    seen = ReviewSchedule.where(user: @user).for_course(course).count
    enrolment.update!(completed_at: @now) if seen >= total
  end
end
