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

      Result.new(attempt: attempt, schedule: schedule, outcome: outcome)
    end
  end
end
