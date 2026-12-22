module Api
  module V1
    class CoursesController < ApplicationController
      def index
        authorize Course
        courses = policy_scope(Course).order(:title)
        render json: { courses: courses.map { |c| summary(c) } }
      end

      def show
        course = policy_scope(Course).find_by!(slug: params[:slug])
        authorize course

        render json: {
          course: summary(course).merge(
            units: course.units.includes(lessons: :retrieval_items).map { |u| unit_json(u) }
          )
        }
      end

      def enrol
        course = policy_scope(Course).find_by!(slug: params[:slug])
        authorize course, :enrol?

        enrolment = Enrolment.find_or_create_by!(user: current_user, course: course) do |e|
          e.started_at = Time.current
        end

        render json: { enrolment: { id: enrolment.id, started_at: enrolment.started_at } },
               status: :created
      end

      private

      def summary(course)
        enrolment = Enrolment.find_by(user: current_user, course: course)

        {
          id: course.id, title: course.title, slug: course.slug,
          summary: course.summary, published: course.published?,
          item_count: course.retrieval_items.count,
          # The three numbers, for everybody. A learner seeing that four of
          # thirty people still hold the material is the honest context for
          # their own result.
          coverage: CourseCoverage.new(course).as_json,
          me: enrolment && {
            enrolled: true,
            completed: enrolment.completed?,
            retained: enrolment.retained?,
            holding_ratio: enrolment.holding_ratio
          }
        }
      end

      def unit_json(unit)
        {
          id: unit.id, title: unit.title, position: unit.position,
          lessons: unit.lessons.map do |lesson|
            {
              id: lesson.id, title: lesson.title, body: lesson.body,
              position: lesson.position, item_count: lesson.retrieval_items.size
            }
          end
        }
      end
    end
  end
end
