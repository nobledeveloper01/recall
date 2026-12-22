# Test setup builds records for whichever organisation it names, usually before
# any Current.organisation exists and sometimes for two organisations in one
# example. That is deliberate cross-organisation work, so the factories say so
# rather than the models leaving the fence off.
#
# Both hooks are needed on every fenced model: Rails evaluates the default
# scope inside `new` as well as on reads, because it uses the scope's where
# values to seed attributes on a new record. Wrapping only the save still
# raises during build.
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

    initialize_with { User.unscoped_across_organisations { User.new(attributes) } }
    to_create { |user| User.unscoped_across_organisations { user.save! } }
  end

  factory :course do
    organisation
    sequence(:title) { |n| "Course #{n}" }
    sequence(:slug)  { |n| "course-#{n}" }
    published_at { Time.current }

    initialize_with { Course.unscoped_across_organisations { Course.new(attributes) } }
    to_create { |course| Course.unscoped_across_organisations { course.save! } }
  end

  factory :cohort do
    organisation
    course
    sequence(:name) { |n| "Cohort #{n}" }
    starts_on { Date.current }

    initialize_with { Cohort.unscoped_across_organisations { Cohort.new(attributes) } }
    to_create { |cohort| Cohort.unscoped_across_organisations { cohort.save! } }
  end

  factory :enrolment do
    organisation
    user
    course
    started_at { Time.current }

    initialize_with { Enrolment.unscoped_across_organisations { Enrolment.new(attributes) } }
    to_create { |e| Enrolment.unscoped_across_organisations { e.save! } }
  end

  # Not fenced: these hang off a course, which is.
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

  factory :review_attempt do
    organisation
    user
    retrieval_item
    grade { 4 }
    answered_at { Time.current }
    interval_days_before { 1 }
  end
end
