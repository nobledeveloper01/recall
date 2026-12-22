require "rails_helper"

RSpec.describe Scheduler::SM2 do
  subject(:scheduler) { described_class.new }

  let(:today) { Date.new(2026, 12, 22) }

  def advance(**overrides)
    scheduler.advance(**{ grade: 5, on: today }.merge(overrides))
  end

  describe "the interval ladder" do
    it "puts a brand new item one day out" do
      outcome = advance(repetitions: 0)
      expect(outcome.interval_days).to eq(1)
      expect(outcome.next_due_on).to eq(today + 1)
    end

    it "puts the second correct answer six days out" do
      outcome = advance(repetitions: 1, interval_days: 1)
      expect(outcome.interval_days).to eq(6)
    end

    # From the third repetition the gap is the previous gap times the ease,
    # which is the only part of SM-2 that actually compounds.
    it "multiplies by the ease from the third repetition on" do
      outcome = advance(repetitions: 2, interval_days: 6, ease: 2.5)
      expect(outcome.interval_days).to eq(15)
    end

    it "keeps compounding" do
      outcome = advance(repetitions: 3, interval_days: 15, ease: 2.5)
      expect(outcome.interval_days).to eq(38)
    end

    # With a low ease the multiplication can round to the same interval, which
    # would stall the item forever. It has to move at least one day.
    it "always moves forward even when the ease would round it flat" do
      outcome = advance(repetitions: 5, interval_days: 1, ease: 1.3)
      expect(outcome.interval_days).to be > 1
    end
  end

  describe "failure" do
    it "resets the ladder and schedules for tomorrow" do
      outcome = advance(grade: 1, repetitions: 7, interval_days: 240, ease: 2.5)
      expect(outcome.interval_days).to eq(1)
      expect(outcome.repetitions).to eq(0)
      expect(outcome.next_due_on).to eq(today + 1)
    end

    it "counts the lapse" do
      expect(advance(grade: 0, lapses: 2).lapses).to eq(3)
    end

    it "does not count a lapse on a pass" do
      expect(advance(grade: 3, lapses: 2).lapses).to eq(2)
    end

    # The reset loses the interval but keeps the ease penalty, so an item that
    # keeps being forgotten climbs back more slowly each time.
    it "keeps the ease penalty across the reset" do
      first = advance(grade: 0, ease: 2.5)
      second = scheduler.advance(grade: 0, ease: first.ease, on: today)
      expect(second.ease).to be < first.ease
    end
  end

  describe "the ease factor" do
    # EF' = EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02)), from the paper.
    {
      5 => 2.60, 4 => 2.50, 3 => 2.36, 2 => 2.18, 1 => 1.96, 0 => 1.70
    }.each do |grade, expected|
      it "moves 2.5 to #{expected} on a grade of #{grade}" do
        expect(advance(grade: grade, ease: 2.5).ease).to eq(expected)
      end
    end

    it "never falls below the floor of 1.3" do
      outcome = advance(grade: 0, ease: 1.3)
      expect(outcome.ease).to eq(1.3)
    end

    it "stays at the floor however many times it is failed" do
      ease = 2.5
      10.times { ease = scheduler.advance(grade: 0, ease: ease, on: today).ease }
      expect(ease).to eq(1.3)
    end
  end

  describe "what counts as correct" do
    (3..5).each do |grade|
      it "treats #{grade} as a pass" do
        expect(advance(grade: grade)).to be_correct
      end
    end

    (0..2).each do |grade|
      it "treats #{grade} as a failure" do
        expect(advance(grade: grade)).not_to be_correct
      end
    end
  end

  it "refuses a grade outside 0-5" do
    expect { advance(grade: 6) }.to raise_error(ArgumentError, /grade must be 0-5/)
    expect { advance(grade: -1) }.to raise_error(ArgumentError, /grade must be 0-5/)
  end

  # The scheduler never touches the database, which is why these examples can
  # run without one and why the algorithm can be reasoned about on its own.
  it "is a pure function of its arguments" do
    args = { grade: 4, interval_days: 10, ease: 2.1, repetitions: 3, on: today }
    expect(scheduler.advance(**args)).to eq(scheduler.advance(**args))
  end
end
