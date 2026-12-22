require "rails_helper"

RSpec.describe "/api/v1/courses" do
  let(:organisation) { create(:organisation) }
  let(:learner) { create(:user, organisation: organisation) }
  let(:admin) { create(:user, :admin, organisation: organisation) }
  let!(:course) { create(:course, organisation: organisation, slug: "ndpr") }
  let!(:draft) do
    create(:course, organisation: organisation, slug: "draft", published_at: nil)
  end

  before { Current.organisation = organisation }

  def json = response.parsed_body

  describe "what each role can see" do
    it "shows a learner only published courses" do
      get "/api/v1/courses", headers: auth_headers(learner)
      expect(json["courses"].map { |c| c["slug"] }).to contain_exactly("ndpr")
    end

    # Somebody has to be able to look at a course before it ships.
    it "shows an administrator drafts as well" do
      get "/api/v1/courses", headers: auth_headers(admin)
      expect(json["courses"].map { |c| c["slug"] }).to contain_exactly("ndpr", "draft")
    end

    it "does not let a learner open a draft by guessing its slug" do
      get "/api/v1/courses/draft", headers: auth_headers(learner)
      expect(response).to have_http_status(:not_found)
    end

    it "never shows another organisation's courses" do
      outsider = create(:user, organisation: create(:organisation))
      get "/api/v1/courses", headers: auth_headers(outsider)
      expect(json["courses"]).to be_empty
    end
  end

  describe "enrolling" do
    it "enrols the person and is safe to repeat" do
      post "/api/v1/courses/ndpr/enrol", headers: auth_headers(learner)
      expect(response).to have_http_status(:created)
      first = json["enrolment"]["id"]

      post "/api/v1/courses/ndpr/enrol", headers: auth_headers(learner)
      expect(json["enrolment"]["id"]).to eq(first)
      expect(Enrolment.where(user: learner, course: course).count).to eq(1)
    end
  end

  describe "the three numbers on the listing" do
    it "reports them for every course, with the small-sample flag" do
      get "/api/v1/courses", headers: auth_headers(learner)
      coverage = json["courses"].first["coverage"]

      expect(coverage).to include("enrolled", "completed", "retained",
                                  "sample_too_small", "floor")
      expect(coverage["retention_rate"]).to be_nil   # nobody enrolled yet
    end

    it "tells the reader where they stand once they are enrolled" do
      post "/api/v1/courses/ndpr/enrol", headers: auth_headers(learner)
      get "/api/v1/courses", headers: auth_headers(learner)

      me = json["courses"].find { |c| c["slug"] == "ndpr" }["me"]
      expect(me["enrolled"]).to be(true)
      expect(me["completed"]).to be(false)
      expect(me["retained"]).to be(false)
    end
  end

  it "returns the material in order" do
    unit = create(:unit, course: course, title: "Lawful basis", position: 0)
    create(:unit, course: course, title: "Breach response", position: 1)
    create(:lesson, unit: unit, title: "Why you may hold it", position: 0)

    get "/api/v1/courses/ndpr", headers: auth_headers(learner)
    expect(json["course"]["units"].map { |u| u["title"] })
      .to eq([ "Lawful basis", "Breach response" ])
  end
end
