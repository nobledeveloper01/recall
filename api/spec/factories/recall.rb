FactoryBot.define do
  factory :organisation do
    sequence(:name) { |n| "Organisation #{n}" }
    sequence(:slug) { |n| "org-#{n}" }
  end

  factory :user do
    organisation
    sequence(:name) { |n| "Person #{n}" }
    sequence(:email) { |n| "person#{n}@example.test" }
    password { "a-long-enough-password" }
    role { "learner" }

    trait(:coach) { role { "coach" } }
    trait(:admin) { role { "admin" } }
  end

  factory :course do
    organisation
    sequence(:title) { |n| "Course #{n}" }
    sequence(:slug)  { |n| "course-#{n}" }
    published_at { Time.current }
  end

  factory :unit do
    course
    sequence(:title) { |n| "Unit #{n}" }
  end

  factory :lesson do
    unit
    sequence(:title) { |n| "Lesson #{n}" }
  end

  factory :retrieval_item do
    lesson
    sequence(:prompt) { |n| "What is fact #{n}?" }
    answer { "The answer" }
  end

  factory :enrolment do
    organisation
    user
    course
    started_at { Time.current }
  end
end
