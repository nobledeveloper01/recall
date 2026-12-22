# Signed, short-lived bearer tokens.
#
# The token carries a user id and an expiry and nothing else. It deliberately
# does not carry the organisation id: a token that asserts its own organisation
# lets a tampered payload choose whose learners to read, so the organisation is
# always looked up from the user record on every request.
class AuthToken
  ALGORITHM = "HS256"
  TTL = 12.hours

  class InvalidToken < StandardError; end

  class << self
    def issue(user, now: Time.current)
      JWT.encode({ sub: user.id, iat: now.to_i, exp: (now + TTL).to_i },
                 secret, ALGORITHM)
    end

    def user_from(token)
      payload, = JWT.decode(token, secret, true, algorithm: ALGORITHM)

      # This lookup has to precede the fence: the token's subject is the
      # identity, and the identity decides which organisation the request runs
      # as. Deactivated people are refused here, not only at sign-in — if
      # withdrawing access waited for the token to expire, "revoked" would mean
      # "in up to twelve hours".
      user = User.unscoped_across_organisations { User.find_by(id: payload["sub"]) }
      return nil if user.nil? || user.deactivated_at.present?
      return nil if issued_before_password_change?(payload, user)

      user
    rescue JWT::DecodeError, JWT::ExpiredSignature => e
      raise InvalidToken, e.message
    end

    private

    # A token issued before the password changed belongs to a session opened
    # with the old password. Comparing against the issue time the token already
    # carries revokes those sessions without a session store.
    #
    # Truncated to the second, which is the resolution of the JWT iat claim.
    # Without that, a token issued in the same second as the change looks older
    # than it, and the person is signed out of the session they just used to
    # change their password.
    def issued_before_password_change?(payload, user)
      changed = user.password_changed_at
      return false if changed.nil?

      payload["iat"].to_i < changed.to_i
    end

    def secret = Rails.application.secret_key_base
  end
end
