require "rails_helper"

RSpec.describe "/api/v1/queue" do
  let(:organisation) { create(:organisation) }
  let(:learner) { create(:user, organisation: organisation) }
  let(:course) { create(:course, organisation: organisation) }
  let(:unit) { create(:unit, course: course) }

  before { Current.organisation = organisation }

  def item_at(position, lesson:)
    create(:retrieval_item, lesson: lesson, position: position,
                            prompt: "Q#{position}", answer: "A#{position}")
  end

  def enrol!
    create(:enrolment, organisation: organisation, user: learner, course: course)
  end

  describe "fresh material" do
    let(:lesson) { create(:lesson, unit: unit, position: 0) }

    before do
      enrol!
      15.times { |i| item_at(i, lesson: lesson) }
      Current.reset
    end

    # Without a cap, enrolling drops the whole course on somebody at once and
    # the backlog arrives as overdue reviews a week later.
    it "caps how much new material arrives in one day" do
      get "/api/v1/queue", headers: auth_headers(learner)

      expect(response).to have_http_status(:ok)
      expect(json["fresh"].size).to eq(DailyQueue::FRESH_PER_DAY)
      expect(json["counts"]["fresh_remaining"]).to eq(15)
      expect(json["counts"]["fresh_cap"]).to eq(DailyQueue::FRESH_PER_DAY)
    end

    it "hands out fresh material in the order the course is written" do
      get "/api/v1/queue", headers: auth_headers(learner)
      expect(json["fresh"].map { |c| c["prompt"] }).to eq((0...10).map { |i| "Q#{i}" })
    end

    it "gives a fresh card no history, rather than zeroes that read as a bad score" do
      get "/api/v1/queue", headers: auth_headers(learner)
      expect(json["fresh"].first["history"]).to be_nil
    end

    it "stops offering an item once it has been answered" do
      get "/api/v1/queue", headers: auth_headers(learner)
      first = json["fresh"].first["id"]

      post "/api/v1/queue/answers",
           params: { retrieval_item_id: first, grade: 5 },
           headers: auth_headers(learner)
      expect(response).to have_http_status(:ok)

      get "/api/v1/queue", headers: auth_headers(learner)
      expect(json["fresh"].map { |c| c["id"] }).not_to include(first)
    end
  end

  describe "answering" do
    let(:lesson) { create(:lesson, unit: unit) }
    let!(:item) { item_at(0, lesson: lesson) }

    before { enrol! && Current.reset }

    it "says whether it was right, and when it comes back" do
      post "/api/v1/queue/answers",
           params: { retrieval_item_id: item.id, grade: 5 },
           headers: auth_headers(learner)

      expect(json["correct"]).to be(true)
      expect(json["answer"]).to eq("A0")
      expect(Date.parse(json["next_due_on"])).to eq(Date.current + 1)
    end

    it "brings a failed item back tomorrow rather than hiding it" do
      post "/api/v1/queue/answers",
           params: { retrieval_item_id: item.id, grade: 1 },
           headers: auth_headers(learner)

      expect(json["correct"]).to be(false)
      expect(json["interval_days"]).to eq(1)
    end

    it "refuses a grade outside the scale" do
      post "/api/v1/queue/answers",
           params: { retrieval_item_id: item.id, grade: 9 },
           headers: auth_headers(learner)
      expect(response).to have_http_status(:bad_request)
    end

    # A schedule for a course nobody is enrolled on would never be counted by
    # any coverage query, which reads as lost data months later.
    it "refuses an item from a course the person is not enrolled on" do
      other = create(:course, organisation: organisation)
      stray = item_at(0, lesson: create(:lesson, unit: create(:unit, course: other)))
      Current.reset

      post "/api/v1/queue/answers",
           params: { retrieval_item_id: stray.id, grade: 5 },
           headers: auth_headers(learner)

      expect(response).to have_http_status(:forbidden)
      expect(json["error"]).to eq("not_enrolled")
      expect(ReviewSchedule.unscoped_across_organisations { ReviewSchedule.count }).to eq(0)
    end

    it "never resolves an item belonging to another organisation" do
      outsider_org = create(:organisation)
      Current.organisation = outsider_org
      outsider_course = create(:course, organisation: outsider_org)
      foreign = item_at(0, lesson: create(:lesson, unit: create(:unit, course: outsider_course)))
      Current.reset

      post "/api/v1/queue/answers",
           params: { retrieval_item_id: foreign.id, grade: 5 },
           headers: auth_headers(learner)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "due material" do
    let(:lesson) { create(:lesson, unit: unit) }
    let!(:item) { item_at(0, lesson: lesson) }

    before { enrol! && Current.reset }

    it "puts overdue cards before cards that merely became due today" do
      later = item_at(1, lesson: lesson)
      Current.organisation = organisation
      RecordAnswer.new(user: learner, retrieval_item: item, grade: 5,
                       on: Date.current - 10, now: 10.days.ago).call
      RecordAnswer.new(user: learner, retrieval_item: later, grade: 5,
                       on: Date.current - 1, now: 1.day.ago).call
      Current.reset

      get "/api/v1/queue", headers: auth_headers(learner)
      expect(json["due"].first["prompt"]).to eq("Q0")
      expect(json["due"].first["history"]["overdue"]).to be(true)
      expect(json["counts"]["overdue"]).to eq(1)
    end
  end

  it "refuses an unauthenticated request" do
    get "/api/v1/queue"
    expect(response).to have_http_status(:unauthorized)
  end

  def json = response.parsed_body
end

# The reveal-then-grade loop only works if the answer is already on the client
# when the learner presses "show answer".
RSpec.describe "the answer on a queue card" do
  let(:organisation) { create(:organisation) }
  let(:learner) { create(:user, organisation: organisation) }
  let(:course) { create(:course, organisation: organisation) }

  before { Current.organisation = organisation }

  it "travels with the card, before any grade is recorded" do
    unit = create(:unit, course: course)
    lesson = create(:lesson, unit: unit)
    create(:retrieval_item, lesson: lesson, prompt: "Breach window?", answer: "72 hours")
    create(:enrolment, organisation: organisation, user: learner, course: course)

    get "/api/v1/queue", headers: auth_headers(learner)

    card = response.parsed_body["fresh"].first
    expect(card["prompt"]).to eq("Breach window?")
    expect(card["answer"]).to eq("72 hours")
    expect(ReviewAttempt.count).to eq(0)
  end
end
