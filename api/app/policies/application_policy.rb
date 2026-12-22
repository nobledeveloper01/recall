class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?   = false
  def show?    = false
  def create?  = false
  def update?  = false
  def destroy? = false

  # Learners read and answer. Coaches additionally see other people's progress.
  # Only administrators change the material, because a coach editing a course
  # mid-cohort changes what their own numbers mean.
  def learner? = user.present?
  def coach?   = user&.coach? || user&.admin?
  def admin?   = user&.admin?

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve = scope.all
  end
end
