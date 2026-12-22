class Organisation < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :courses, dependent: :destroy
  has_many :enrolments, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9-]+\z/,
                             message: "may use lowercase letters, numbers and hyphens" }
end
