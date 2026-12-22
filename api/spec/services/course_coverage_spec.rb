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
