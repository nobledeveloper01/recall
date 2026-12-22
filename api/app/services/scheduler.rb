# The scheduling algorithm sits behind this door so it can be replaced.
#
# SM-2 is the starting point because it is short, published, and explainable
# in an interview. FSRS is the better modern choice — it fits its parameters to
# a real review corpus instead of assuming one — but fitting needs a corpus this
# project does not have yet. When there is one, implementing FSRS means adding
# a class with the same `advance` signature and changing this method.
module Scheduler
  # The shape every scheduler returns. A plain value, so the algorithm can be
  # tested without touching the database.
  Outcome = Data.define(
    :interval_days, :ease, :repetitions, :lapses, :next_due_on, :correct
  ) do
    def correct? = correct
  end

  def self.default = SM2.new
end
