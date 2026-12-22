# What one person has to answer today.
#
# Two kinds of card, deliberately kept apart rather than shuffled into one
# list. Due cards are things they have seen before and the schedule says are
# ready to be tested again. Fresh cards are first exposure — material from a
# course they are enrolled on that they have never been asked about.
#
# Fresh cards are capped per day. Without a cap, enrolling on a course puts
# four hundred questions in front of somebody on day one, they answer forty,
# and the other three hundred and sixty arrive as a wall of overdue reviews a
# week later. The cap is the difference between a schedule and a backlog.
class DailyQueue
  FRESH_PER_DAY = 10
  MAX_DUE = 60

  def initialize(user, on: Date.current)
    @user = user
    @on = on
  end

  def as_json(*)
    {
      as_of: @on,
      due: due.map { |schedule| card(schedule.retrieval_item, schedule: schedule) },
      fresh: fresh.map { |item| card(item) },
      counts: {
        due: due_count, overdue: overdue_count,
        fresh_remaining: fresh_remaining, fresh_cap: FRESH_PER_DAY
      }
    }
  end

  # Oldest due date first, so anything overdue is answered before anything
  # that merely became due this morning.
  def due
    @due ||= ReviewSchedule.where(user: @user)
                           .due_on(@on)
                           .includes(retrieval_item: { lesson: :unit })
                           .order(:next_due_on, :id)
                           .limit(MAX_DUE)
                           .to_a
  end

  def fresh
    @fresh ||= unseen_items.limit(FRESH_PER_DAY).to_a
  end

  def due_count     = @due_count     ||= ReviewSchedule.where(user: @user).due_on(@on).count
  def overdue_count = @overdue_count ||= ReviewSchedule.where(user: @user).overdue_on(@on).count
  def fresh_remaining = @fresh_remaining ||= unseen_items.count

  private

  # Everything on an enrolled course that this person has never been scheduled
  # on. NOT IN is safe here because retrieval_item_id is NOT NULL; with a
  # nullable column it would silently return nothing.
  def unseen_items
    RetrievalItem.joins(lesson: :unit)
                 .where(units: { course_id: enrolled_course_ids })
                 .where.not(id: seen_item_ids)
                 .order("units.position ASC, lessons.position ASC, retrieval_items.position ASC")
  end

  def seen_item_ids = ReviewSchedule.where(user: @user).select(:retrieval_item_id)

  def enrolled_course_ids = Enrolment.where(user: @user).select(:course_id)

  def card(item, schedule: nil)
    {
      id: item.id,
      prompt: item.prompt,
      # The answer travels with the card, because the learner has to see it
      # before grading themselves — reveal, compare, then rate. Withholding it
      # until after the grade would mean rating a recall you had not checked.
      #
      # There is nothing to protect here: the grade is self-reported, so a
      # learner who wants to look early is only cheating their own schedule.
      # Retrieval practice assumes an honest participant; an exam would not,
      # and an exam is a different product.
      answer: item.answer,
      kind: item.kind,
      choices: item.choices,
      lesson: { id: item.lesson_id, title: item.lesson.title },
      course_id: item.lesson.unit.course_id,
      # Nil for a fresh card: there is no history to report yet, and sending
      # zeroes would read as "answered, badly".
      history: schedule && {
        repetitions: schedule.repetitions,
        lapses: schedule.lapses,
        interval_days: schedule.interval_days,
        due_on: schedule.next_due_on,
        overdue: schedule.overdue?(@on)
      }
    }
  end
end
