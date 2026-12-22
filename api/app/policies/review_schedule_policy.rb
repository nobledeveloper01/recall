class ReviewSchedulePolicy < ApplicationPolicy
  def index?  = learner?
  def answer? = learner?

  class Scope < ApplicationPolicy::Scope
    # Nobody reads another person's queue, not even a coach. A coach sees
    # aggregates about their cohort; the queue is the learner's own.
    def resolve = scope.where(user_id: user.id)
  end
end
