# Row-scoped multi-tenancy, ported from Baseline.
#
# The default scope means nobody can write Enrolment.all and quietly read
# another organisation's learners: there is no path to the table that is not
# already filtered. Crossing that line has to be deliberate and visible, which
# is what `unscoped_across_organisations` is for — the nightly scheduler job
# genuinely needs it, and it should be obvious in the diff when it is used.
module OrganisationScoped
  extend ActiveSupport::Concern

  class MissingOrganisationError < StandardError; end

  included do
    belongs_to :organisation

    default_scope do
      if Current.organisation_id
        where(organisation_id: Current.organisation_id)
      elsif Thread.current[:recall_allow_cross_organisation]
        all
      else
        raise MissingOrganisationError,
          "#{name} was queried with no Current.organisation. Wrap deliberate " \
          "cross-organisation work in #{name}.unscoped_across_organisations."
      end
    end

    before_validation { self.organisation ||= Current.organisation }

    validate :organisation_must_match_current_request
  end

  class_methods do
    def unscoped_across_organisations
      previous = Thread.current[:recall_allow_cross_organisation]
      Thread.current[:recall_allow_cross_organisation] = true
      unscoped { yield }
    ensure
      Thread.current[:recall_allow_cross_organisation] = previous
    end
  end

  private

  def organisation_must_match_current_request
    return if Current.organisation_id.nil?
    return if organisation_id == Current.organisation_id

    errors.add(:organisation_id, "does not belong to the current organisation")
  end
end
