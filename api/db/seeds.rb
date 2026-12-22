# Seeds a demonstration organisation with two courses and a spread of learners
# whose histories are built by actually answering questions through the
# scheduler, rather than by writing plausible-looking rows directly. Data that
# never went through the code under test is data that can disagree with it.

Current.reset

ActiveRecord::Base.transaction do
  # Organisation is the tenant, so it carries no fence of its own. The cascade
  # does reach fenced models, and the flag is thread-wide rather than per-class,
  # so opening it on any one of them covers the whole delete.
  User.unscoped_across_organisations do
    Organisation.where(slug: "lagos-advisory").destroy_all
  end

  org = Organisation.create!(name: "Lagos Advisory Partners", slug: "lagos-advisory")
  Current.organisation = org

  make_user = lambda do |name, email, role|
    User.unscoped_across_organisations do
      User.create!(organisation: org, name: name, email: email, role: role,
                   password: "demo-password")
    end
  end

  admin = make_user.call("Adaeze Obi", "admin@lagos-advisory.test", "admin")
  make_user.call("Chidi Nwosu", "coach@lagos-advisory.test", "coach")

  CONTENT = {
    "ndpr-for-client-teams" => {
      title: "NDPR for client-facing teams",
      summary: "What the Nigeria Data Protection Regulation asks of anyone who " \
               "handles client records, and what it does not.",
      units: {
        "Lawful basis" => {
          "Why you are allowed to hold the data" => [
            [ "Name the six lawful bases for processing under the NDPR.",
              "Consent, contract, legal obligation, vital interests, public interest, legitimate interest." ],
            [ "Is consent the strongest lawful basis?",
              "No. It is simply one of six, and it is the easiest to withdraw, which makes it the weakest to rely on for work you must keep doing." ],
            [ "A client asks you to delete everything. Which obligations can override that?",
              "A legal obligation to retain records, such as tax or anti-money-laundering retention periods." ]
          ],
          "Consent that would survive a challenge" => [
            [ "What makes consent invalid under the NDPR?",
              "Consent that is bundled, pre-ticked, or a condition of a service that does not need it." ],
            [ "How long does consent last?",
              "Until it is withdrawn. It is not a one-off signature; withdrawal has to be as easy as giving it." ]
          ]
        },
        "Breach response" => {
          "The seventy-two hours" => [
            [ "How long do you have to report a reportable breach to NITDA?",
              "72 hours from becoming aware of it." ],
            [ "Does the clock start when the breach happened or when you found it?",
              "When you became aware of it. A breach discovered months later still starts the clock on discovery." ],
            [ "Is every breach reportable?",
              "No. Only those likely to result in risk to the rights and freedoms of the people whose data it is." ]
          ],
          "Telling the people affected" => [
            [ "When must you tell the individuals, not just the regulator?",
              "When the breach is likely to result in high risk to them." ],
            [ "What can remove the duty to tell individuals?",
              "Encryption or another measure that makes the data unintelligible to whoever took it." ]
          ]
        }
      }
    },
    "coaching-conversations" => {
      title: "Coaching conversations",
      summary: "The difference between advising and coaching, and why the " \
               "distinction changes what you say first.",
      units: {
        "Listening" => {
          "Three levels of listening" => [
            [ "What is the difference between level one and level two listening?",
              "Level one is listening to your own reaction; level two is listening to the other person's words and meaning." ],
            [ "What is level three listening?",
              "Attending to everything around the words: tone, pace, energy, what is avoided." ]
          ],
          "The question behind the question" => [
            [ "Why is \"why did you do that?\" usually a poor coaching question?",
              "It asks for justification, which puts the person on the defensive instead of into reflection." ],
            [ "Rewrite \"why did you do that?\" as a coaching question.",
              "\"What were you hoping would happen?\"" ]
          ]
        }
      }
    }
  }.freeze

  courses = CONTENT.map do |slug, spec|
    course = Course.create!(organisation: org, slug: slug, title: spec[:title],
                            summary: spec[:summary], published_at: Time.current)

    spec[:units].each_with_index do |(unit_title, lessons), unit_index|
      unit = Unit.create!(course: course, title: unit_title, position: unit_index)

      lessons.each_with_index do |(lesson_title, items), lesson_index|
        lesson = Lesson.create!(unit: unit, title: lesson_title, position: lesson_index,
                                body: "#{lesson_title}. Read this, then answer the questions " \
                                      "below from memory rather than from the page.")

        items.each_with_index do |(prompt, answer), item_index|
          RetrievalItem.create!(lesson: lesson, prompt: prompt, answer: answer,
                                position: item_index)
        end
      end
    end

    course
  end

  main = courses.first

  # Eight learners with deliberately different histories, so the three numbers
  # on the dashboard are not all the same figure. Every answer goes through
  # RecordAnswer, which means the schedules and the attempt log agree with each
  # other because they were produced the same way the application produces them.
  learners = (1..8).map do |n|
    make_user.call("Learner #{n}", "learner#{n}@lagos-advisory.test", "learner")
  end

  items = main.retrieval_items.to_a

  learners.each_with_index do |learner, index|
    Enrolment.create!(organisation: org, user: learner, course: main,
                      started_at: 40.days.ago)

    case index
    when 0..3
      # Finished the material and kept up with it: counted as retaining.
      items.each_with_index do |item, i|
        RecordAnswer.new(user: learner, retrieval_item: item, grade: 5,
                         on: Date.current - (20 - i), now: (20 - i).days.ago).call
      end
      items.each do |item|
        RecordAnswer.new(user: learner, retrieval_item: item, grade: 5,
                         on: Date.current, now: Time.current).call
      end
    when 4..5
      # Finished it, then stopped answering. Their checks are overdue, so they
      # drop out of the retained count without anybody marking them stale.
      items.each_with_index do |item, i|
        RecordAnswer.new(user: learner, retrieval_item: item, grade: 5,
                         on: Date.current - (30 - i), now: (30 - i).days.ago).call
      end
    when 6
      # Part way through the material.
      items.first(items.size / 2).each do |item|
        RecordAnswer.new(user: learner, retrieval_item: item, grade: 4,
                         on: Date.current - 2, now: 2.days.ago).call
      end
    else
      # Enrolled and never started.
      nil
    end
  end

  Enrolment.create!(organisation: org, user: admin, course: courses.last,
                    started_at: 3.days.ago)

  coverage = CourseCoverage.new(main)
  puts "  organisation: #{org.name}"
  puts "  courses:      #{Course.count} (#{RetrievalItem.joins(lesson: :unit).count} questions)"
  puts "  people:       #{User.count}"
  puts "  #{main.title}: enrolled #{coverage.enrolled}, completed #{coverage.completed}, " \
       "retained #{coverage.retained}"
  puts "  sign in as admin@lagos-advisory.test / demo-password"
end

Current.reset
