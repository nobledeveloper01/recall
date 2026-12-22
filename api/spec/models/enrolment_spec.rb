require "rails_helper"

# The point of the product, tested directly: retained is not a badge somebody
# is awarded. It is a statement about today, and it stops being true on its own
# when a scheduled check goes unanswered. No job marks it stale. Time does.
RSpec.describe "retention falling on its own" do
  let(:organisation) { create(:organisation) }
  let(:learner) { create(:user, organisation: organisation) }
  let(:course) { create(:course, organisation: organisation) }
  let(:lesson) { create(:lesson, unit: create(:unit, course: course)) }
  let(:day_one) { Date.new(2026, 12, 22) }

  before { Current.organisation = organisation }

  def answer(item, grade:, on:)
    RecordAnswer.new(user: learner, retrieval_item: item, grade: grade,
                     on: on, now: on.to_time).call
  end

  def coverage(on) = CourseCoverage.new(course, on: on)

  context "one learner who finishes the material" do
    let!(:item) { create(:retrieval_item, lesson: lesson) }
    let!(:enrolment) do
      create(:enrolment, organisation: organisation, user: learner, course: course,
                         completed_at: day_one.to_time)
    end

    it "counts them as retaining it on the day they answer" do
      answer(item, grade: 5, on: day_one)

      expect(enrolment.reload.retained?(day_one)).to be(true)
      expect(coverage(day_one).retained).to eq(1)
    end

    # The whole argument. Nothing is written between these two assertions.
    it "stops counting them once the next check goes unanswered" do
      result = answer(item, grade: 5, on: day_one)
      due = result.schedule.next_due_on
      expect(due).to eq(day_one + 1)

      expect(coverage(due).retained).to eq(1)       # due today, still fine
      expect(coverage(due + 1).retained).to eq(0)   # missed it, gone

      # And it really was only the date that changed.
      expect(ReviewAttempt.count).to eq(1)
    end

    # The test above proves the calculation is right for a date it is handed.
    # This one proves the product is: it calls nothing but the defaults, moves
    # the real clock forward, and watches the number fall with no request
    # made, no job run and no row written in between.
    it "falls on its own as the clock moves, with nothing written" do
      answer(item, grade: 5, on: day_one)

      travel_to(day_one.to_time.change(hour: 12)) do
        expect(enrolment.reload.retained?).to be(true)
        expect(CourseCoverage.new(course).retained).to eq(1)
      end

      attempts = ReviewAttempt.count
      schedules = ReviewSchedule.order(:id).pluck(:id, :next_due_on, :updated_at)

      travel_to((day_one + 3).to_time.change(hour: 12)) do
        expect(enrolment.reload.retained?).to be(false)
        expect(CourseCoverage.new(course).retained).to eq(0)
      end

      expect(ReviewAttempt.count).to eq(attempts)
      expect(ReviewSchedule.order(:id).pluck(:id, :next_due_on, :updated_at))
        .to eq(schedules)
    end

    it "counts them again as soon as they answer the overdue check" do
      answer(item, grade: 5, on: day_one)
      late = day_one + 5
      expect(coverage(late).retained).to eq(0)

      answer(item, grade: 5, on: late)
      expect(coverage(late).retained).to eq(1)
    end

    it "drops them for a wrong answer and takes them back the next day" do
      answer(item, grade: 5, on: day_one)
      answer(item, grade: 1, on: day_one + 1)
      expect(coverage(day_one + 1).retained).to eq(0)

      answer(item, grade: 5, on: day_one + 2)
      expect(coverage(day_one + 2).retained).to eq(1)
    end
  end

  context "the invariant" do
    it "never reports more retained than completed, or completed than enrolled" do
      items = create_list(:retrieval_item, 2, lesson: lesson)
      3.times do |i|
        person = create(:user, organisation: organisation)
        create(:enrolment, organisation: organisation, user: person, course: course,
                           completed_at: i < 2 ? day_one.to_time : nil)
        next unless i.zero?

        items.each do |item|
          RecordAnswer.new(user: person, retrieval_item: item, grade: 5,
                           on: day_one, now: day_one.to_time).call
        end
      end

      c = coverage(day_one)
      expect(c.enrolled).to eq(3)
      expect(c.completed).to eq(2)
      expect(c.retained).to eq(1)
      expect(c.enrolled).to be >= c.completed
      expect(c.completed).to be >= c.retained
    end

    it "does not count somebody who finished but was never checked on anything" do
      create(:retrieval_item, lesson: lesson)
      create(:enrolment, organisation: organisation, user: learner, course: course,
                         completed_at: day_one.to_time)

      expect(coverage(day_one).completed).to eq(1)
      expect(coverage(day_one).retained).to eq(0)
    end
  end
end

# The fence, both halves of it.
RSpec.describe OrganisationScoped do
  let(:mine) { create(:organisation) }
  let(:theirs) { create(:organisation) }

  it "refuses to read without an organisation in scope" do
    Current.reset
    expect { Course.count }.to raise_error(OrganisationScoped::MissingOrganisationError)
  end

  it "refuses to write into another organisation during a normal request" do
    other_course = create(:course, organisation: theirs)
    Current.organisation = mine

    stray = Course.new(organisation: theirs, title: "T", slug: "t")
    expect(stray).not_to be_valid
    expect(stray.errors.full_messages.join).to match(/does not belong to the current/)
    expect(other_course.organisation_id).to eq(theirs.id)
  end

  it "allows it when the hatch is deliberately open" do
    Current.organisation = mine
    expect {
      Course.unscoped_across_organisations do
        Course.create!(organisation: theirs, title: "T", slug: "t")
      end
    }.to change { Course.unscoped_across_organisations { Course.count } }.by(1)
  end

  it "closes the hatch again afterwards, even if the block raises" do
    Current.organisation = mine
    expect {
      Course.unscoped_across_organisations { raise "boom" }
    }.to raise_error("boom")

    expect(Thread.current[:recall_allow_cross_organisation]).to be_falsey
  end
end

RSpec.describe ReviewAttempt do
  let(:organisation) { create(:organisation) }
  let(:learner) { create(:user, organisation: organisation) }

  before { Current.organisation = organisation }

  def an_attempt
    lesson = create(:lesson, unit: create(:unit, course: create(:course, organisation: organisation)))
    create(:review_attempt, organisation: organisation, user: learner,
                            retrieval_item: create(:retrieval_item, lesson: lesson))
  end

  it "refuses to be amended after the fact" do
    attempt = an_attempt
    expect { attempt.update!(grade: 5) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect(attempt.reload.grade).not_to eq(5)
  end

  # Erasing an organisation must take its history with it.
  it "can still be destroyed" do
    attempt = an_attempt
    expect { attempt.destroy! }.to change(described_class, :count).by(-1)
  end
end
