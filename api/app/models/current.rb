# Request-scoped identity. Set once in ApplicationController after the bearer
# token is verified, and read by OrganisationScoped to fence every query.
class Current < ActiveSupport::CurrentAttributes
  attribute :user, :organisation, :request_id

  def organisation_id = organisation&.id

  def user=(user)
    super
    self.organisation = user&.organisation
  end
end
