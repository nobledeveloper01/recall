require "rails_helper"

RSpec.describe CourseCoverage do
  let(:organisation) { create(:organisation) }
  let(:course) { create(:course, organisation: organisation) }
  let(:lesson) { create(:lesson, unit: create(:unit, course: course)) }
  let(:today) { Date.new(2026, 12, 22) }

  before { Current.organisation = organisation }

  def enrol(count, completed: false)
    Array.new(count) do
      person = create(:user, organisation: organisation)
      create(:enrolment, organisation: organisation, user: person, course: course,
                         completed_at: completed ? today.to_time : nil)
      person
    end
  end

  # A percentage over four people moves twenty-five points per person. Printing
  # one would be presenting noise as a measurement, so the figures are withheld
  # and the reason is given rather than left for the reader to infer.
  describe "small samples" do
    it "withholds the percentages below the floor" do
      enrol(4, completed: true)
      json = described_class.new(course, on: today).as_json

      expect(json[:sample_too_small]).to be(true)
      expect(json[:completion_rate]).to be_nil
      expect(json[:retention_rate]).to be_nil
    end

    it "still reports the counts, which are facts" do
      enrol(4, completed: true)
      json = described_class.new(course, on: today).as_json

      expect(json[:enrolled]).to eq(4)
      expect(json[:completed]).to eq(4)
    end

    it "reports the percentages once the floor is reached" do
      enrol(5, completed: true)
      json = described_class.new(course, on: today).as_json

      expect(json[:sample_too_small]).to be(false)
      expect(json[:completion_rate]).to eq(100.0)
    end

    it "says what the floor is, so the number is not a mystery" do
      expect(described_class.new(course, on: today).as_json[:floor])
        .to eq(described_class::SMALL_SAMPLE_FLOOR)
    end

    it "does not divide by zero on a course nobody has taken" do
      json = described_class.new(course, on: today).as_json
      expect(json[:enrolled]).to eq(0)
      expect(json[:retention_rate]).to be_nil
    end
  end

  describe "tenant isolation" do
    it "never counts another organisation's learners" do
      enrol(5, completed: true)
      expect(described_class.new(course, on: today).enrolled).to eq(5)

      other = create(:organisation)
      Current.organisation = other
      expect(described_class.new(course, on: today).enrolled).to eq(0)
    end
  end
end

# Retention is computed twice: in Ruby by Enrolment#retained?, one enrolment at
# a time, and in SQL by CourseCoverage, across everyone at once. Both are worth
# keeping — the aggregate cannot be a hundred Ruby calls, and the single case
# should not be a database round trip — but two implementations of one rule can
# drift apart without either looking wrong on its own. A mutation that removed
# the overdue check from the Ruby path was caught by exactly one test; the rest
# were asserting against SQL and never noticed. This pins them together.
RSpec.describe "the two retention implementations" do
  let(:organisation) { create(:organisation) }
  let(:course) { create(:course, organisation: organisation) }
  let(:lesson) { create(:lesson, unit: create(:unit, course: course)) }
  let(:day_one) { Date.new(2026, 3, 2) }

  before { Current.organisation = organisation }

  it "agree across every state a learner can be in" do
    items = create_list(:retrieval_item, 3, lesson: lesson)

    # One learner per situation the rule has to distinguish.
    situations = {
      current: ->(user) { items.each { |i| answer(user, i, grade: 5, on: day_one) } },
      overdue: ->(user) { items.each { |i| answer(user, i, grade: 5, on: day_one - 10) } },
      failed: ->(user) { items.each { |i| answer(user, i, grade: 1, on: day_one) } },
      partial: ->(user) { answer(user, items.first, grade: 5, on: day_one) },
      untouched: ->(_user) { },
      mixed: lambda do |user|
        answer(user, items[0], grade: 5, on: day_one)
        answer(user, items[1], grade: 5, on: day_one - 10)
        answer(user, items[2], grade: 5, on: day_one)
      end
    }

    enrolments = situations.map do |name, setup|
      user = create(:user, organisation: organisation, email: "#{name}@test.test")
      enrolment = create(:enrolment, organisation: organisation, user: user, course: course)
      setup.call(user)
      enrolment.update!(completed_at: day_one.to_time) if name != :untouched
      enrolment
    end

    in_ruby = enrolments.count { |e| e.reload.retained?(day_one) }
    in_sql = CourseCoverage.new(course, on: day_one).retained

    expect(in_sql).to eq(in_ruby)
    # And the fixture is not trivially all-or-nothing, which would agree by luck.
    expect(in_ruby).to be > 0
    expect(in_ruby).to be < enrolments.size
  end

  def answer(user, item, grade:, on:)
    Current.user = user
    RecordAnswer.new(user: user, retrieval_item: item, grade: grade, on: on).call
  end
end
