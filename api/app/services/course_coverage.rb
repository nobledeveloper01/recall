# The three numbers, counted in the database rather than in Ruby.
#
# Enrolled and completed are counts of things that happened. Retained is a
# question about today: it asks whether every check that has come due has been
# answered and whether the last answer to each was right. That is why it is a
# query and not a column — tomorrow the same rows give a different answer, with
# nobody having touched them.
class CourseCoverage
  # Below this many people a percentage is noise with a decimal point. Four
  # learners means each one moves the figure 25 points, and a reader who sees
  # "75%" will not picture three people. Under the floor the API returns the
  # counts and a reason, and the UI shows those instead.
  SMALL_SAMPLE_FLOOR = 5

  def initialize(course, on: Date.current)
    @course = course
    @on = on
  end

  def as_json(*)
    {
      enrolled: enrolled,
      completed: completed,
      retained: retained,
      as_of: @on,
      # Nil rather than a number, so a caller that forgets to check cannot
      # accidentally render a percentage this data does not support.
      completion_rate: rate(completed),
      retention_rate: rate(retained),
      sample_too_small: too_small?,
      floor: SMALL_SAMPLE_FLOOR
    }
  end

  def enrolled  = @enrolled  ||= enrolments.count
  def completed = @completed ||= enrolments.completed.count

  def retained
    @retained ||= enrolments.completed
                            .where(has_any_schedule)
                            .where.not(has_a_broken_schedule)
                            .count
  end

  def too_small? = enrolled < SMALL_SAMPLE_FLOOR

  private

  def enrolments = Enrolment.where(course: @course)

  def rate(count)
    return nil if too_small? || enrolled.zero?

    (count.fdiv(enrolled) * 100).round(1)
  end

  # Somebody who completed the material but has never been checked on any of it
  # has demonstrated nothing, so they are not counted as retaining it.
  def has_any_schedule
    Enrolment.sanitize_sql_array([ <<~SQL.squish, @course.organisation_id ])
      EXISTS (SELECT 1 FROM review_schedules rs
              WHERE rs.user_id = enrolments.user_id
                AND rs.organisation_id = ?
                AND rs.retrieval_item_id IN (#{course_item_ids.to_sql}))
    SQL
  end

  # One missed check or one wrong last answer is enough. Strict, and it heals
  # itself: a wrong answer comes back tomorrow.
  def has_a_broken_schedule
    Enrolment.sanitize_sql_array([ <<~SQL.squish, @course.organisation_id, @on ])
      EXISTS (SELECT 1 FROM review_schedules rs
              WHERE rs.user_id = enrolments.user_id
                AND rs.organisation_id = ?
                AND rs.retrieval_item_id IN (#{course_item_ids.to_sql})
                AND (rs.last_correct = FALSE OR rs.next_due_on < ?))
    SQL
  end

  # Interpolated directly, which is only safe because it contains no user
  # input: it is an id from a record already fenced to this organisation.
  def course_item_ids
    RetrievalItem.joins(lesson: :unit)
                 .where(units: { course_id: @course.id })
                 .select(:id)
  end
end
