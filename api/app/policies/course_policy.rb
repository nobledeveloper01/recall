class CoursePolicy < ApplicationPolicy
  def index? = learner?
  def show?  = learner?
  def enrol? = learner?

  # Only administrators change the material. A coach editing a course
  # mid-cohort would silently change what their own retention figures mean.
  def create?  = admin?
  def update?  = admin?
  def destroy? = admin?

  class Scope < ApplicationPolicy::Scope
    # Learners and coaches see published courses. Administrators also see
    # drafts, because somebody has to be able to look at one before it ships.
    def resolve
      return scope.all if user&.admin?

      scope.published
    end
  end
end
