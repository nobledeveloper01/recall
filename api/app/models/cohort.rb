class Cohort < ApplicationRecord
  include OrganisationScoped

  belongs_to :course
  belongs_to :coach, class_name: "User", optional: true, inverse_of: :coached_cohorts
  has_many :enrolments, dependent: :nullify

  validates :name, presence: true
  validates :starts_on, presence: true
  validate :coach_must_be_a_coach

  private

  def coach_must_be_a_coach
    return if coach.nil?
    return if coach.coach? || coach.admin?

    errors.add(:coach, "must be a coach or an administrator")
  end
end
