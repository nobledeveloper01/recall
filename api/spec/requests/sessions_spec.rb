require "rails_helper"

RSpec.describe "/api/v1/session" do
  let(:organisation) { create(:organisation) }
  let!(:learner) do
    create(:user, organisation: organisation, email: "learner@example.test",
                  password: "a-long-enough-password")
  end

  def sign_in(email:, password:)
    post "/api/v1/session", params: { email: email, password: password }
  end

  it "issues a token for the right password" do
    sign_in(email: "learner@example.test", password: "a-long-enough-password")

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["token"]).to be_present
    expect(response.parsed_body.dig("user", "organisation", "name"))
      .to eq(organisation.name)
  end

  it "refuses the wrong password" do
    sign_in(email: "learner@example.test", password: "not-the-password")
    expect(response).to have_http_status(:unauthorized)
  end

  # A different message for an unknown address would turn this endpoint into a
  # way of asking which people have accounts here.
  it "gives the same answer for an unknown address as for a wrong password" do
    sign_in(email: "nobody@example.test", password: "a-long-enough-password")
    unknown = [ response.status, response.parsed_body ]

    sign_in(email: "learner@example.test", password: "wrong")
    expect([ response.status, response.parsed_body ]).to eq(unknown)
  end

  it "refuses a deactivated person even with the right password" do
    learner.update!(deactivated_at: Time.current)
    sign_in(email: "learner@example.test", password: "a-long-enough-password")
    expect(response).to have_http_status(:unauthorized)
  end

  describe "the token" do
    def token_for(user) = AuthToken.issue(user)

    it "identifies the person on a protected route" do
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{token_for(learner)}" }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.dig("user", "email")).to eq("learner@example.test")
    end

    it "is refused when absent, malformed or signed by something else" do
      get "/api/v1/me"
      expect(response).to have_http_status(:unauthorized)

      get "/api/v1/me", headers: { "Authorization" => "Bearer not-a-token" }
      expect(response).to have_http_status(:unauthorized)

      forged = JWT.encode({ sub: learner.id, exp: 1.hour.from_now.to_i },
                          "a-different-secret-at-least-32-bytes-long", "HS256")
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{forged}" }
      expect(response).to have_http_status(:unauthorized)
    end

    it "is refused once it has expired" do
      old = AuthToken.issue(learner, now: 13.hours.ago)
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{old}" }
      expect(response).to have_http_status(:unauthorized)
    end

    # Revocation without a session store: the token already carries when it was
    # issued, so changing the password invalidates everything older.
    it "is refused once the password has changed under it" do
      token = token_for(learner)
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
      expect(response).to have_http_status(:ok)

      learner.update!(password_changed_at: 1.second.from_now)
      get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
      expect(response).to have_http_status(:unauthorized)
    end

    it "does not sign out the session that did the changing" do
      now = Time.current
      token = AuthToken.issue(learner, now: now)
      learner.update!(password_changed_at: now)

      get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
      expect(response).to have_http_status(:ok)
    end

    # The token names a person, never an organisation, so there is no field a
    # forged payload could use to pick whose data to read.
    it "carries no organisation claim" do
      payload, = JWT.decode(token_for(learner), Rails.application.secret_key_base,
                            true, algorithm: "HS256")
      expect(payload.keys).to contain_exactly("sub", "iat", "exp")
    end
  end
end
