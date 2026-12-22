class User < ApplicationRecord
  include OrganisationScoped

  ROLES = %w[learner coach admin].freeze
  MINIMUM_PASSWORD_LENGTH = 12

  has_secure_password

  has_many :enrolments, dependent: :destroy
  has_many :courses, through: :enrolments
  has_many :review_schedules, dependent: :destroy
  has_many :review_attempts, dependent: :destroy
  has_many :coached_cohorts, class_name: "Cohort", foreign_key: :coach_id,
                             dependent: :nullify, inverse_of: :coach

  validates :name, presence: true
  validates :email, presence: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP },
                    uniqueness: { scope: :organisation_id, case_sensitive: false }
  validates :role, inclusion: { in: ROLES }
  validates :password, length: { minimum: MINIMUM_PASSWORD_LENGTH },
                       if: -> { password.present? }

  normalizes :email, with: ->(e) { e.strip.downcase }

  scope :active, -> { where(deactivated_at: nil) }

  def active? = deactivated_at.nil?
  def coach? = role == "coach"
  def admin? = role == "admin"
end
