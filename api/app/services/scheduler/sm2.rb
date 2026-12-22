module Scheduler
  # SM-2, as published by Piotr Woźniak for SuperMemo 2 (1987).
  #
  # Grades are the original 0-5 self-assessment: 5 is perfect recall, 3 is
  # correct but effortful, and anything below 3 counts as a failure. The
  # product only ever shows learners three buttons, which map onto 5, 3 and 1 —
  # a six-point self-rating asks people to measure something they cannot.
  class SM2
    MINIMUM_EASE = 1.3
    STARTING_EASE = 2.5
    FIRST_INTERVAL = 1
    SECOND_INTERVAL = 6
    PASSING_GRADE = 3

    def advance(grade:, interval_days: 0, ease: STARTING_EASE,
                repetitions: 0, lapses: 0, on: Date.current)
      raise ArgumentError, "grade must be 0-5, got #{grade.inspect}" unless (0..5).cover?(grade)

      correct = grade >= PASSING_GRADE

      # Order matters and implementations disagree about it. The published
      # algorithm computes the new interval from the ease the item had going
      # in, and only then updates the ease for next time. Updating first
      # compounds this answer's ease change into this answer's interval, which
      # is a different algorithm that happens to look identical in a demo.
      if correct
        next_repetitions = repetitions + 1
        next_interval = interval_for(next_repetitions, interval_days, ease.to_f)
        next_lapses = lapses
      else
        # A failure resets the ladder but keeps the ease penalty, so an item
        # somebody keeps forgetting comes back faster each time round.
        next_repetitions = 0
        next_interval = FIRST_INTERVAL
        next_lapses = lapses + 1
      end

      next_ease = adjust_ease(ease.to_f, grade)

      Outcome.new(
        interval_days: next_interval,
        ease: next_ease,
        repetitions: next_repetitions,
        lapses: next_lapses,
        next_due_on: on + next_interval,
        correct: correct
      )
    end

    private

    # Repetition 1 is tomorrow, repetition 2 is six days later, and from then
    # on the gap is multiplied by the ease factor. The 1 and 6 are SM-2's, not
    # mine, and they are named rather than inlined so the next person can see
    # that they are the algorithm's constants and not a guess.
    def interval_for(repetitions, previous_interval, ease)
      case repetitions
      when 1 then FIRST_INTERVAL
      when 2 then SECOND_INTERVAL
      else [ (previous_interval * ease).round, previous_interval + 1 ].max
      end
    end

    # EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02)), floored at 1.3.
    # Applied on every answer, right or wrong, as in the original.
    def adjust_ease(ease, grade)
      miss = 5 - grade
      adjusted = ease + (0.1 - miss * (0.08 + miss * 0.02))
      [ adjusted, MINIMUM_EASE ].max.round(2)
    end
  end
end
