class Course < ApplicationRecord
  include OrganisationScoped

  has_many :units, -> { order(:position) }, dependent: :destroy, inverse_of: :course
  has_many :lessons, through: :units
  has_many :retrieval_items, through: :lessons
  has_many :enrolments, dependent: :destroy
  has_many :cohorts, dependent: :destroy

  validates :title, presence: true
  validates :slug, presence: true,
                   uniqueness: { scope: :organisation_id },
                   format: { with: /\A[a-z0-9-]+\z/ }

  scope :published, -> { where.not(published_at: nil) }

  def published? = published_at.present?
end
