module Api
  module V1
    # The screen the product exists for: what this person has to recall today.
    class QueueController < ApplicationController
      def show
        authorize ReviewSchedule, :index?
        render json: DailyQueue.new(current_user).as_json
      end

      def answer
        authorize ReviewSchedule, :answer?

        value = grade
        return bad_grade if value.nil?

        item = retrieval_item
        return not_enrolled unless enrolled_on?(item)

        result = RecordAnswer.new(
          user: current_user, retrieval_item: item, grade: value
        ).call

        render json: {
          correct: result.outcome.correct?,
          answer: item.answer,
          next_due_on: result.schedule.next_due_on,
          interval_days: result.schedule.interval_days,
          remaining: DailyQueue.new(current_user).due_count
        }
      end

      private

      def retrieval_item
        # Scoped through the course, which is fenced, so an id from another
        # organisation does not resolve here.
        RetrievalItem.joins(lesson: { unit: :course })
                     .where(courses: { id: Course.select(:id) })
                     .find(params[:retrieval_item_id])
      end

      # Checked here rather than left to the scheduler. The scheduler raises on
      # a bad grade, which is right for a library and wrong for a request: it
      # would reach the client as a 500, as though the server were at fault.
      def grade
        value = Integer(params[:grade])
        return nil unless (0..5).cover?(value)

        value
      rescue ArgumentError, TypeError
        nil
      end

      def bad_grade
        render json: { error: "invalid_grade",
                       message: "grade must be a whole number from 0 to 5." },
               status: :bad_request
      end

      # Answering something you are not enrolled on would create a schedule
      # that no course coverage query would ever count, which looks like data
      # loss later. Refuse it at the door instead.
      def enrolled_on?(item)
        Enrolment.exists?(user: current_user, course_id: item.lesson.unit.course_id)
      end

      def not_enrolled
        render json: { error: "not_enrolled",
                       message: "You are not enrolled on the course this question belongs to." },
               status: :forbidden
      end
    end
  end
end
